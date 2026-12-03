#!/usr/bin/env bash
# Open an nst workspace's frontend on the first free port from 3001, after making
# sure the local AgentOS SDK server and the Agno API accept that origin (CORS).
#
# Usage: open-nst.sh [workspace-name-or-path] [--no-open]
# Env overrides: OPEN_NST_START_PORT, OPEN_NST_SDK_PORT, OPEN_NST_API_URL,
#                OPEN_NST_API_CONTAINER, OPEN_NST_BROWSER (app name for `open -a`)
set -euo pipefail

START_PORT="${OPEN_NST_START_PORT:-3001}"
SDK_PORT="${OPEN_NST_SDK_PORT:-7777}"
API_URL="${OPEN_NST_API_URL:-http://localhost:7090}"
API_CONTAINER="${OPEN_NST_API_CONTAINER:-agent-os-api-dev}"
LOG_DIR="${TMPDIR:-/tmp}"; LOG_DIR="${LOG_DIR%/}/open-nst"
# One allowlist covers every port this script hands out, so servers restart once, not per workspace.
CORS_RANGE_END=3020

target=""
open_browser=1
for arg in "$@"; do
  case "$arg" in
    --no-open) open_browser=0 ;;
    *) target="$arg" ;;
  esac
done

log() { printf '[open-nst] %s\n' "$*" >&2; }
die() { log "error: $*"; exit 1; }
listening_pids() { lsof -nP -t -iTCP:"$1" -sTCP:LISTEN 2>/dev/null || true; }
pid_cwd() { lsof -a -p "$1" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p'; }

# --- Resolve workspace (name, path, or current directory) -------------------
# Inside a Git checkout `nst list` only shows that repo's workspaces, so list from / to see all of them.
workspaces="$(cd / && nst list --json)"
[ -n "$target" ] || target="$PWD"
if [ -d "$target" ]; then
  abs="$(cd "$target" && pwd -P)"
  row="$(jq -c --arg p "$abs" '[.data[] | select(.workspacePath as $w | $p == $w or ($p | startswith($w + "/")))][0] // empty' <<<"$workspaces")"
else
  # Same branch name can exist in several repos; prefer the repo we are standing in.
  here="$(git rev-parse --show-toplevel 2>/dev/null || true)"
  row="$(jq -c --arg n "$target" --arg here "$here" '[.data[] | select(.branch == $n or .gitBranch == $n)] | sort_by(.sourcePath != $here) | .[0] // empty' <<<"$workspaces")"
fi
[ -n "$row" ] || die "no nst workspace matches '$target' (see: nst list)"
ws_name="$(jq -r '.branch' <<<"$row")"
ws_path="$(jq -r '.workspacePath' <<<"$row")"
source_repo="$(jq -r '.sourcePath' <<<"$row")"
log "workspace: $ws_name ($ws_path)"

# --- Pick a port: reuse this workspace's running dev server, else first free --
port=""
for p in $(seq "$START_PORT" $((START_PORT + 98))); do
  pids="$(listening_pids "$p")"
  if [ -z "$pids" ]; then
    [ -n "$port" ] || port="$p"
    continue
  fi
  for pid in $pids; do
    if [ "$(pid_cwd "$pid")" = "$ws_path" ]; then
      port="$p"; reuse=1; break 2
    fi
  done
done
[ -n "$port" ] || die "no free port in $START_PORT-$((START_PORT + 98))"
origin="http://localhost:$port"

origins_json() {
  local end=$(( port > CORS_RANGE_END ? port : CORS_RANGE_END ))
  seq 3000 "$end" | jq -R '"http://localhost:" + .' | jq -sc .
}

# True when a CORS preflight from $origin is accepted by $1.
cors_ok() {
  curl -s -m 5 -o /dev/null -D - -X OPTIONS \
    -H "Origin: $origin" -H "Access-Control-Request-Method: GET" "$1" 2>/dev/null \
    | tr -d '\r' | grep -qi "^access-control-allow-origin: \($origin\|\*\)$"
}

wait_for() { # wait_for <seconds> <command...>
  local secs="$1"; shift
  for _ in $(seq "$secs"); do "$@" && return 0; sleep 1; done
  return 1
}

# --- SDK server: relaunch with CORS_ORIGIN_LIST if it rejects the origin ----
ensure_sdk_cors() {
  local pids pid cmd cwd
  pids="$(listening_pids "$SDK_PORT")"
  [ -n "$pids" ] || { log "sdk: nothing on :$SDK_PORT, skipped"; return; }
  if cors_ok "http://localhost:$SDK_PORT/health"; then log "sdk: :$SDK_PORT already allows $origin"; return; fi

  # With uvicorn --reload both the reloader and its worker hold the socket; restart the reloader.
  for pid in $pids; do
    cmd="$(ps -o command= -p "$pid")"
    case "$cmd" in *multiprocessing*) continue ;; esac
    break
  done
  cwd="$(pid_cwd "$pid")"
  log "sdk: restarting '$cmd' in $cwd with CORS for $origin"
  kill "$pid"
  wait_for 15 sh -c "[ -z \"\$(lsof -nP -t -iTCP:$SDK_PORT -sTCP:LISTEN)\" ]" \
    || { pkill -P "$pid" 2>/dev/null || true; kill -9 "$pid" 2>/dev/null || true; sleep 1; }

  # Word-split on purpose: ps flattens argv, so arguments containing spaces are not supported.
  # shellcheck disable=SC2086
  (cd "$cwd" && CORS_ORIGIN_LIST="$(origins_json)" nohup $cmd >"$LOG_DIR/sdk-$SDK_PORT.log" 2>&1 & disown)
  wait_for 60 cors_ok "http://localhost:$SDK_PORT/health" \
    || die "sdk did not come back with CORS for $origin; see $LOG_DIR/sdk-$SDK_PORT.log"
  log "sdk: ready (log: $LOG_DIR/sdk-$SDK_PORT.log)"
}

# --- API: write CORS_ORIGIN_LIST to the mounted .env and restart container --
ensure_api_cors() {
  local src env_file line
  if cors_ok "$API_URL/"; then log "api: $API_URL already allows $origin"; return; fi
  src="$(docker inspect "$API_CONTAINER" --format '{{range .Mounts}}{{if eq .Destination "/app"}}{{.Source}}{{end}}{{end}}' 2>/dev/null)" \
    || { log "api: container $API_CONTAINER not found, skipped"; return; }
  env_file="$src/.env"
  line="CORS_ORIGIN_LIST=$(origins_json)"
  if grep -q '^CORS_ORIGIN_LIST=' "$env_file" 2>/dev/null; then
    sed -i '' "s|^CORS_ORIGIN_LIST=.*|$line|" "$env_file"
  else
    printf '\n%s\n' "$line" >>"$env_file"
  fi
  log "api: set CORS_ORIGIN_LIST in $env_file, restarting $API_CONTAINER"
  docker restart "$API_CONTAINER" >/dev/null
  wait_for 90 cors_ok "$API_URL/" || die "api did not come back with CORS for $origin (docker logs $API_CONTAINER)"
  log "api: ready"
}

mkdir -p "$LOG_DIR"
ensure_sdk_cors
ensure_api_cors

# --- Frontend ---------------------------------------------------------------
fe_log="$LOG_DIR/fe-${ws_name//\//--}.log"
if [ "${reuse:-0}" = 1 ]; then
  log "fe: already running for $ws_name on $origin"
else
  log "fe: starting on $origin (log: $fe_log)"
  (cd "$ws_path" && nohup nst run --repo "$source_repo" "$ws_name" -- pnpm dev --port "$port" --strictPort >"$fe_log" 2>&1 & disown)
  wait_for 90 curl -s -m 2 -o /dev/null "$origin" || die "frontend did not start; see $fe_log"
fi

if [ "$open_browser" = 1 ]; then
  if [ -n "${OPEN_NST_BROWSER:-}" ]; then open -a "$OPEN_NST_BROWSER" "$origin"; else open "$origin"; fi
fi

jq -n --arg ws "$ws_name" --arg path "$ws_path" --arg url "$origin" --arg log "$fe_log" \
  '{workspace: $ws, path: $path, url: $url, log: $log}'
