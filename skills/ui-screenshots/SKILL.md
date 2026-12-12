---
name: ui-screenshots
description: Attach screenshots of UI you built or changed to the chat. For fixes and improvements, show the before shot with the problem marked by a red box and an arrow, then a clean after shot. Use whenever you build, change, polish, fix, or review a web UI and have a way to capture the page, including before and after comparisons.
---

# UI screenshots

Show the UI you built; do not only describe it. Attach screenshots to the
chat as you work and in the final reply. Embed each one with Markdown image
syntax and its absolute file path. If the host cannot show images, give the
file path.

- New UI: screenshot each meaningful state you built (default, loading,
  empty, error, and so on) and each variant when there are several.
- Changed or improved UI, including bug fixes: attach a before shot with the
  bug or problem marked by a red box and an arrow, then a clean after shot.
  The before shows what was wrong; the after speaks for itself.
- Mark the after shot too only when the change is very small, such as a 1px
  alignment or a subtle color, so the reader would miss it unmarked.
- Capture at native resolution, losslessly. A browser extension's plain
  `screenshot` action is a 1x JPEG, which blurs text on a retina display. Use
  its `zoom` action on a region with `save_to_disk: true` and no `scale`
  (scale shrinks the saved file too). `zoom` saves a PNG, but its output is
  capped at about 1.2 megapixels, so crop to the area that shows the change:
  a sheet, a row, a component. The result should be close to
  `region × devicePixelRatio`; when it is not, shrink the region. Use
  Playwright or CDP with `deviceScaleFactor: 2` when those are available.
- Keep the marks out of the code. Draw them in the page right before capture
  and remove them right after:

```js
// Box + arrow around the problem (or a tiny change); capture, then run the cleanup line.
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
})('<selector of the element to mark>')
// Cleanup: document.getElementById('agent-annotation')?.remove()
```

Run it with the browser tool's JavaScript action, scroll the element into
view first, and run the snippet again for each element to mark. If you cannot
run scripts in the page, mark the screenshot with any image tool you have.

## In PR descriptions

PRs that touch UI carry screenshots in the description:

- New UI: one screenshot of the new UI.
- Changed or improved UI, including bug fixes: two screenshots. First the
  before, with the bug or problem marked by a red box and an arrow, then a
  clean after. Mark the after too only when the change is very small.

Take the before shot from the base branch, such as the primary checkout or the
running `main` app, before you switch to the change.

GitHub only renders images it can fetch, so a local path does not work. Upload
each image and use the URL you get back:

1. Preferred: open the PR edit form in the browser, drop the image into the
   description field, and copy the `user-attachments` URL that GitHub inserts.
   Use the `browser-testing` skill to drive the browser. Local:
   `/Users/anurag/kafka/fleet/skills/browser-testing/SKILL.md` on macOS or `/home/anurag/fleet/skills/browser-testing/SKILL.md` on Linux. GitHub:
   https://github.com/anuragts/fleet/blob/main/skills/browser-testing/SKILL.md.
2. Fallback: commit the images to an orphan `pr-assets` branch and link them as
   `https://github.com/<owner>/<repo>/blob/pr-assets/<pr-number>/<name>.png?raw=true`.

Never commit screenshots to the PR branch itself. Put the images under a short
`Before` / `After` label, after the summary and before the verification line.
