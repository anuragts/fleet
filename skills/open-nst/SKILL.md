---
name: open-nst
description: Open the frontend of an nst workspace in the browser with local backends ready. Allows the workspace's origin through CORS on the running AgentOS SDK server (port 7777) and the Agno API, then starts the dev server on the first free port from 3001. Use when asked to "open nst", open, run, or preview a workspace's frontend, or when an nst workspace UI hits CORS errors against the SDK or API.
---

# open-nst

Opens an nst workspace's frontend against the local SDK and API.

```sh
~/.claude/skills/open-nst/scripts/open-nst.sh [workspace-name-or-path] [--no-open]
```

With no argument it uses the workspace that contains the current directory.
The script prints one JSON line with `workspace`, `path`, `url`, and `log`.
Report the URL to the user.

## What it does

1. Resolves the workspace through `nst list --json`. It matches a branch name
   or any path inside a workspace.
2. Picks a port. If a dev server for this workspace is already listening on
   3001–3099, it reuses that port. Otherwise it takes the first free port
   from 3001.
3. **SDK (`:7777`)**: sends a CORS preflight from the chosen origin. If the
   SDK rejects it, the script restarts the running process (same command, same
   directory) with `CORS_ORIGIN_LIST` set to `localhost:3000`–`3020` plus the
   chosen port. The SDK's built-in defaults are kept. If nothing listens on
   7777, it skips this step.
4. **API (`agent-os-api-dev` on `:7090`)**: sends the same preflight. If the
   API rejects it, the script writes `CORS_ORIGIN_LIST` into the `.env` of the
   repo mounted at `/app` and restarts the container. Dev mode already allows
   3000–3002, so this only happens for later ports.
5. Starts `pnpm dev --port <port> --strictPort` through `nst run`, so the
   workspace runtime environment applies. It waits for the port to answer,
   then opens the URL.

Each step checks before it acts, so re-running the script is safe. Since the
allowlist covers a range, the servers restart at most once in normal use.

## Overrides

| Env | Default |
| --- | --- |
| `OPEN_NST_START_PORT` | `3001` |
| `OPEN_NST_SDK_PORT` | `7777` |
| `OPEN_NST_API_URL` | `http://localhost:7090` |
| `OPEN_NST_API_CONTAINER` | `agent-os-api-dev` |
| `OPEN_NST_BROWSER` | default browser (e.g. `Helium` for `open -a Helium`) |

Pass `--no-open` when another tool drives the browser, such as the
`browser-testing` skill. Local:
`/Users/anurag/kafka/fleet/skills/browser-testing/SKILL.md` on macOS or `/home/anurag/fleet/skills/browser-testing/SKILL.md` on Linux. GitHub:
https://github.com/anuragts/fleet/blob/main/skills/browser-testing/SKILL.md.

## Caveats

- Restarting the SDK moves it out of the user's terminal. Its output goes to
  `$TMPDIR/open-nst/sdk-7777.log`. Mention this when it happens.
- The SDK restart re-runs the flattened `ps` command line, so arguments that
  contain spaces will break it. Restart it by hand with `CORS_ORIGIN_LIST` in
  that case.
- The API's dev redirect domain is still `http://localhost:3000`. Sign in
  on 3000 first; localhost cookies are shared across ports.
- Run it from an agent session that allows background processes. The dev
  server and the SDK keep running after the script exits.
- Stop the frontend with `lsof -t -iTCP:<port> -sTCP:LISTEN | xargs kill`.
