---
name: ui-screenshots
description: Attach screenshots of UI you built or changed to the chat, marking each change with a red box and an arrow. Use whenever you build, change, polish, fix, or review a web UI and have a way to capture the page, including before and after comparisons.
---

# UI screenshots

Show the UI you built; do not only describe it. Attach screenshots to the
chat as you work and in the final reply. Embed each one with Markdown image
syntax and its absolute file path. If the host cannot show images, give the
file path.

- New UI: screenshot each meaningful state you built (default, loading,
  empty, error, and so on) and each variant when there are several.
- Changed or improved UI: mark the change with a red box and an arrow, so the
  reader finds it without comparing pixels. Attach a before shot when you have
  one, then the marked after shot.
- Keep the marks out of the code. Draw them in the page right before capture
  and remove them right after:

```js
// Box + arrow around the changed element; capture, then run the cleanup line.
;((selector) => {
  const r = document.querySelector(selector).getBoundingClientRect()
  const red = '#e11d48'
  const left = r.left > 96, top = r.top > 96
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
    </svg>`
  document.body.append(overlay)
})('<selector of the changed element>')
// Cleanup: document.getElementById('agent-annotation')?.remove()
```

Run it with the browser tool's JavaScript action, scroll the element into
view first, and run the snippet again for each changed element. If you cannot
run scripts in the page, mark the screenshot with any image tool you have.

## In PR descriptions

PRs that touch UI carry screenshots in the description:

- New UI: one screenshot of the new UI.
- Changed or improved UI: two screenshots. First the before, then the after
  with the change marked by a red box and an arrow.

Take the before shot from the base branch, such as the primary checkout or the
running `main` app, before you switch to the change.

GitHub only renders images it can fetch, so a local path does not work. Upload
each image and use the URL you get back:

1. Preferred: open the PR edit form in the browser, drop the image into the
   description field, and copy the `user-attachments` URL that GitHub inserts.
   Use the `browser-testing` skill to drive the browser. Local:
   `/Users/anurag/kafka/fleet/skills/browser-testing/SKILL.md`. GitHub:
   https://github.com/anuragts/fleet/blob/main/skills/browser-testing/SKILL.md.
2. Fallback: commit the images to an orphan `pr-assets` branch and link them as
   `https://github.com/<owner>/<repo>/blob/pr-assets/<pr-number>/<name>.png?raw=true`.

Never commit screenshots to the PR branch itself. Put the images under a short
`Before` / `After` label, after the summary and before the verification line.
