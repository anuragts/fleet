---
name: file-pr
description: File concise pull requests when the user asks to create or open a PR.
metadata:
  harness: [claude, codex]
  platform: [darwin, linux]
  scope: fleet
---

# File PR

Before filing, check whether a PR for this branch already exists. Review the
diff locally against `origin/main` to make sure its contents match the goal.

PR titles usually become commit messages, so follow the repository's title
conventions. Look at recently merged PRs and Git history for examples. Prefer a
concise, human-readable title that explains why the change matters:

BAD
> ❌ perf(server): negotiate permessage-deflate on the websocket

GOOD
> ✅ perf(server): cut websocket frame size by 70%+ with gzipping

Open the description with a simple explanation of the problem based on the
user's original prompt, then briefly explain the solution. Do not lead with an
implementation inventory:

BAD
> ❌ Removed implicit workspace carry-over from every "new thread" entry point (cmd
> +n / cmd+shift+o, sidebar v1/v2 buttons, command palette). New threads inherit
> only the project from context; branch, worktree, and env mode always come from
> the configured defaults. Deleted buildContextualThreadOptions,
> startNewThreadInProjectFromContext, and the v1 sidebar's seed-context machinery.

GOOD
> ✅ My "new worktree" default was ignored when starting new threads on existing
> worktrees. Super unintuitive. Now your preferences always apply.

If the PR touches UI, the description needs screenshots: one for new UI, and
two (a before with the problem marked, then a clean after) for changed or
improved UI. Capture the before
shot from the base branch before filing. Follow
ui-screenshots at `/Users/anurag/kafka/fleet/skills/ui-screenshots/SKILL.md` on macOS or `/home/anurag/fleet/skills/ui-screenshots/SKILL.md` on Linux.
Fallback: [GitHub](https://github.com/anuragts/fleet/blob/main/skills/ui-screenshots/SKILL.md).
