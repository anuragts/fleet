---
name: find-ui-bugs
description: Hunt for frontend bugs in a running web app and its code, then report them in the chat. Drives a real browser to find UI bugs and returns annotated screenshots (red box, arrow, label) with a one-line fix each, matches the UI against a Figma design when a Figma link is in the chat or the PR description, then reviews the frontend code for bugs and improvements. Both lists are ranked P0, P1, P2, and so on, and tagged Now or Later. Use when the user runs /find-ui-bugs or asks to find, hunt, audit, or QA UI or frontend bugs.
---

# Find UI bugs

Find real frontend bugs and show them. You report bugs; you do not fix them.
Make no code changes unless the user asks.

Run two passes on the target the user names: a page, feature, route, PR, or
the whole app. If there is no target, use the current branch's frontend
changes, or the main screens when the branch has none.

1. **UI pass**: use the app in a real browser and capture each bug.
2. **Design pass**: when a Figma link exists, match the UI against the design.
3. **Code pass**: review the frontend code behind those screens.

## 1. UI pass

Choose and drive the browser with the `browser-testing` skill: Helium's
sandbox profile first, then the available Claude or Codex browser extension,
then computer use, then any other browser you can control. Local:
`/Users/anurag/kafka/fleet/skills/browser-testing/SKILL.md` on macOS or `/home/anurag/fleet/skills/browser-testing/SKILL.md` on Linux. GitHub:
https://github.com/anuragts/fleet/blob/main/skills/browser-testing/SKILL.md.
If no browser can be controlled, say so and run the code pass alone.

Use the app the way a user would. On each screen, look for:

- Layout: overflow, clipping, overlap, misalignment, spacing off the 4px/8px
  grid, layout shift while data loads, broken narrow and wide widths.
- States: missing or wrong loading, empty, error, partial-data, and success
  states, spinners where a skeleton belongs, blank screens on failure.
- Interaction: dead or double-firing clicks, missing hover, focus, active, and
  disabled states, lost input, duplicate submits, broken back/forward or reload.
- Accessibility: keyboard traps, unreachable controls, invisible focus rings,
  missing labels, low contrast.
- Content: truncated or wrapping text, long names and numbers, wrong copy,
  dark-mode leftovers.
- Console errors and failed network requests, when the tools expose them.

Reproduce each bug once more before you report it. Skip anything you cannot
reproduce, or list it as unconfirmed.

### Annotated screenshots

Capture each bug at native resolution, the way the `ui-screenshots` skill
describes. Local: `/Users/anurag/kafka/fleet/skills/ui-screenshots/SKILL.md` on macOS or `/home/anurag/fleet/skills/ui-screenshots/SKILL.md` on Linux.
GitHub: https://github.com/anuragts/fleet/blob/main/skills/ui-screenshots/SKILL.md.
Crop to the part that shows the bug.

Mark every bug shot with a red box, an arrow, and a short label that says
what is wrong. Draw the marks in the page right before capture and remove them
right after:

```js
// Box + arrow + label on the bug; capture, then run the cleanup line.
;((selector, label) => {
  const r = document.querySelector(selector).getBoundingClientRect()
  const red = '#e11d48'
  const left = r.left > 160, top = r.top > 96
  const [sx, ex] = left ? [r.left - 72, r.left - 8] : [r.right + 72, r.right + 8]
  const [sy, ey] = top ? [r.top - 56, r.top - 8] : [r.bottom + 56, r.bottom + 8]
  const overlay = document.createElement('div')
  overlay.id = 'agent-annotation'
  overlay.style.cssText = 'position:fixed;inset:0;pointer-events:none;z-index:2147483647'
  overlay.innerHTML = `
    <div style="position:absolute;left:${r.left - 4}px;top:${r.top - 4}px;width:${r.width + 8}px;height:${r.height + 8}px;border:3px solid ${red};border-radius:6px"></div>
    <svg width="100%" height="100%" style="position:absolute;inset:0">
      <defs><marker id="agent-arrow" markerWidth="8" markerHeight="8" refX="6" refY="4" orient="auto"><path d="M0,0 L8,4 L0,8z" fill="${red}"/></marker></defs>
      <line x1="${sx}" y1="${sy}" x2="${ex}" y2="${ey}" stroke="${red}" stroke-width="4" marker-end="url(#agent-arrow)"/>
    </svg>
    <div style="position:absolute;${left ? `right:${innerWidth - sx + 4}px` : `left:${sx + 4}px`};top:${sy - 12}px;max-width:240px;padding:4px 8px;border-radius:4px;background:${red};color:#fff;font:600 12px/16px system-ui">${label}</div>`
  document.body.append(overlay)
})('<selector of the buggy element>', '<what is wrong, in a few words>')
// Cleanup: document.getElementById('agent-annotation')?.remove()
```

Run the snippet again for each element in the same shot. If you cannot run
scripts in the page, draw the same marks with any image tool you have.

Screenshots belong in this chat only:

- Save them outside the repository, in the session scratchpad or a temp
  directory.
- Never commit them, upload them to GitHub, or post them in PRs, issues, or
  comments.
- Embed each one in the reply with Markdown image syntax and its absolute path.
  If the host cannot show images, give the path.

## 2. Design pass

### Find the Figma link

Look in both places and use every `figma.com` link you find:

1. The chat: links the user gave in this conversation.
2. The PR description: the open PR for the current branch, or the PR the user
   named. Read it with the host's pull request tool, or
   `gh pr view --json body,url`, and pull out `figma.com/design/...` links.

If neither has a link, skip this pass and say so in the coverage note. Do not
ask for a link unless the user said there is a design.

### Pull the design

Use the Figma MCP. Follow its server instructions and load its
`figma-design-to-code` skill before calling `get_design_context`.

- Parse `fileKey` and `node-id` from the URL. Convert `-` to `:` in the node id.
  A link without a node id points at the whole file; use `get_metadata` to find
  the frame that matches the screen under test.
- Call `create_session` with the file key first, then `get_screenshot` for the
  reference image, `get_design_context` for layout and component details, and
  `get_variable_defs` for tokens: colors, spacing, radii, type.
- If the Figma MCP is missing or not signed in, say so and skip this pass.

### Match it

Compare the design frame with the same screen in the browser:

- Resize the viewport to the frame's width and put the app in the same state
  and data as the design.
- Put the Figma screenshot next to the browser capture at the same scale, or
  overlay it at half opacity in the page, to spot differences.
- Read exact values with `getComputedStyle` and `getBoundingClientRect` and
  check them against the design: size, position, padding, gap, font family,
  size, weight, line height, letter spacing, color, radius, border, shadow,
  icon, and copy.
- Allow 1px of rounding. Any larger difference is a mismatch.

Report each mismatch as a UI bug titled `Design mismatch: ...`. Mark the
browser capture with the snippet above, and set the label to the
difference, such as `gap 12px, design 16px`. Put the Figma screenshot next to
it. In **Fix**, give the exact value or token from the design. Rank it like any
other bug: a wrong layout or a missing element is P1, a wrong spacing, color, or
type value is P2, and a small polish difference is P3.

## 3. Code pass

Review the components, hooks, state, and data fetching behind the screens you
tested. Use the `senior-code-review` skill when it is installed. Look for:

- Bugs that can happen: race conditions, stale closures, missing effect
  cleanup, unhandled promise rejections, missing error or empty branches,
  wrong keys in lists, null and undefined paths, off-by-one errors.
- Gaps behind the UI bugs: say which code causes each UI bug you found.
- Type holes: `any`, unchecked casts, non-null assertions that hide real nulls.
- Performance: needless re-renders, heavy work in render, request waterfalls,
  imports that bloat the bundle.
- Structure that makes the next change harder: logic duplicated three or more
  times, base components edited instead of feature components.

Cite each finding as `file_path:line` and quote only the lines that matter.

## Ranking

Give every finding a priority and a timing:

| Priority | Meaning |
| --- | --- |
| P0 | Broken flow, data loss, crash, security issue, or blocked access. |
| P1 | Visible bug most users hit, or a state that is wrong or missing. |
| P2 | Visible bug in an edge case, or a likely future bug in the code. |
| P3+ | Polish, consistency, cleanup. |

- **Now**: a small, contained fix you could make right away.
- **Later**: needs design input, a refactor, or backend work.

Sort each section by priority, then put Now ahead of Later within a priority.

## Report

List UI bugs first, then code bugs. Number them continuously so the user can
refer to a bug by number. Use this shape:

```md
## UI bugs

### 1. P0 · Now · Save button does nothing after a failed request
![Save button stuck](/abs/path/to/bug-1.png)
**Where:** /settings/profile, desktop and mobile
**Repro:** Go offline, click Save, go back online, click Save again.
**Fix:** Reset `isSubmitting` in the `catch` block of `useSaveProfile`.

### 2. P2 · Now · Design mismatch: card gap is 12px, design is 16px
![App](/abs/path/to/bug-2-app.png) ![Figma](/abs/path/to/bug-2-figma.png)
**Where:** /dashboard, 1440px ([Figma frame](https://figma.com/design/...))
**Fix:** Use `gap-4` (16px, `spacing/4`) on the card grid.

## Code bugs

### 4. P1 · Later · Effect fetches without cancellation
**Where:** `src/features/profile/use-profile.ts:42`
**Risk:** Switching users quickly shows the previous user's profile.
**Fix:** Pass an `AbortController` signal and abort it in the effect cleanup.
```

- Every UI bug has an annotated screenshot and a one-line **Fix**.
- Every design mismatch has the app capture, the Figma capture, the frame link,
  and the design value.
- Every code bug has a location, the risk, and a one-line **Fix**.
- Write "None found" under a section with no findings. Do not pad the list.
- End with what you covered and what you could not test: browser, widths,
  account role, Figma frames matched (or why there were none), screens skipped,
  and why.
