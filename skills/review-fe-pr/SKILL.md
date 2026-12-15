---
name: review-fe-pr
description: Review an entire frontend PR against the agno-os code quality benchmark PR, refactor it toward 10/10 while preserving behavior and design, verify it, and score it before and after. Use when the user runs /review-fe-pr, or asks to review and refactor, clean up, or raise the code quality of a frontend PR. This edits code. For a bug report without edits, use find-ui-bugs.
---

# Review a frontend PR

Review the entire PR and refactor it to achieve 10/10 code quality. Preserve
existing functionality, design, and user experience.

## Target

Usage: `/review-fe-pr <PR URL or number> [extra instructions]`

Without a PR argument, use the open PR for the current branch. If there is
none, ask which PR to review. Extra instructions narrow or override the defaults
below.

Running this skill authorizes local edits to the PR's code. It does not
authorize committing, pushing, or commenting on GitHub. If the user only asks a
question or wants a review without changes, report findings and edit nothing.

## Benchmark

Code quality benchmark: https://github.com/agno-agi/agno-os/pull/109

Read its actual implementation, not only its description. Start with
`src/components/modals/SettingsModal/` and skip `src/api/generated/`, which is
generated code. Compare the target PR's architecture, readability, component
boundaries, and simplicity against it.

Where the benchmark and the rules below disagree, follow the rules below. For
example, PR #109 uses barrel files and this skill avoids adding them. If you
cannot access the benchmark, say so and score against the rules alone.

## Workflow

1. Read the PR description, the complete diff against its base branch, and the
   repository's `AGENTS.md` or `CLAUDE.md`. Read the surrounding code too, since
   the diff alone hides existing components and conventions.
2. Work in the appropriate `nst` workspace for the PR branch. Use
   [nst](https://github.com/anuragts/nst/blob/main/.claude/skills/nst/SKILL.md),
   not the default git worktree. Preserve any uncommitted work you find.
3. Record the starting point before editing: architecture, the 12 scores below,
   check results, and how the affected UI behaves in the browser.
4. Review against sections 1 to 8. List concrete findings with `file:line`.
5. Refactor what the findings justify.
6. Verify with section 9.
7. Review your own diff again, rescore, and report.

## 1. Feature-based architecture

- Organize everything by feature.
- A feature should be removable by deleting its folder and removing its parent
  integration.
- Colocate feature-specific components, hooks, utilities, types, styles,
  stories, and tests.
- Keep parent components focused on composition.
- Avoid spreading feature-specific logic across shared files.
- Avoid unnecessary abstraction layers and barrel files.
- Make future extensions possible with minimal changes.

## 2. Simplicity and readability

- Follow YAGNI, KISS, and DRY.
- Prefer the simplest implementation that solves the problem.
- Remove dead code, unused imports, and redundant logic.
- Extract repeated logic when there is genuine reuse.
- Avoid premature abstractions and unnecessary helper functions.
- Use descriptive names that explain intent.
- Prefer early returns over deeply nested conditions.
- Keep functions and components focused on one responsibility.
- Add comments only where complex decisions need explanation.
- Avoid introducing new dependencies unless justified.

## 3. React best practices

- Minimize `useEffect` and `useLayoutEffect`.
- Derive values directly during rendering whenever possible.
- Handle user interactions inside event handlers.
- Avoid effects that synchronize redundant state.
- Avoid unnecessary `useMemo`, `useCallback`, and `React.memo`.
- Keep effects that genuinely synchronize with external systems.
- Clean up observers, listeners, timers, and animation frames.
- Avoid unnecessary re-renders and prop drilling.
- Keep rendering pure and safe under concurrent React.
- Separate presentation from behavior and animation logic.

## 4. State management

- Maintain a single source of truth.
- Remove redundant and duplicated state.
- Avoid multiple booleans representing mutually exclusive states.
- Prefer discriminated unions where appropriate.
- Use refs for mutable values that do not affect rendering.
- Keep state as close as possible to its owner.
- Avoid introducing global state for local behavior.
- Handle stale closures, race conditions, and interrupted requests.

## 5. TypeScript quality

Follow the TypeScript practices advocated by Matt Pocock and Theo.

- Never introduce `any`.
- Prefer inferred types.
- Avoid unnecessary type assertions and non-null assertions.
- Derive types from existing components, functions, and APIs.
- Avoid duplicating interfaces and manually maintained types.
- Make invalid states difficult to represent.
- Avoid unnecessary generics.
- Keep types local unless genuinely shared.

## 6. Design system

- Inspect existing design-system components before building UI.
- Reuse the existing Button, Icon, Paragraph, Tooltip, Loader, Dialog, and other
  available components.
- Avoid native HTML controls when an equivalent design-system component exists.
- Leave the base design-system components unchanged. Extend one through a
  reusable variant only when there is a genuine need.
- Keep feature-specific styling inside the feature.
- Use existing design tokens, colors, spacing, and typography. Avoid hardcoded
  values when equivalent tokens exist.
- Avoid duplicating existing components.

## 7. Performance

- Identify actual performance bottlenecks before optimizing.
- Avoid repeatedly processing unchanged data.
- Avoid unnecessary DOM queries and layout measurements.
- Separate DOM reads from writes where appropriate.
- Prefer incremental updates for frequently changing content.
- Avoid unnecessary object allocations in hot paths.
- Check for memory leaks and stale subscriptions.
- Consider bundle size and dependency cost.
- Benchmark before and after meaningful optimizations.
- Verify animation performance under 6x CPU throttling.

## 8. Design engineering

Read and follow the `design-engineering` skill. Local:
`/Users/anurag/kafka/fleet/skills/design-engineering/SKILL.md` on macOS or
`/home/anurag/fleet/skills/design-engineering/SKILL.md` on Linux. GitHub:
https://github.com/anuragts/fleet/blob/main/skills/design-engineering/SKILL.md.

- Preserve visual consistency and existing interactions.
- Prevent flickering, layout shifts, and unnecessary animation.
- Handle loading, empty, error, success, and partial-data states.
- Handle hover, focus, active, and disabled states.
- Support keyboard navigation and reduced motion.
- Preserve accessibility and semantic HTML.
- Verify responsive behavior and light and dark themes.
- Keep animation styling separate from component behavior.

## 9. Testing and verification

- Run existing relevant tests.
- Run TypeScript, ESLint, Prettier, and the production build, using the
  repository's own scripts.
- Verify affected interactions in the actual browser with the `browser-testing`
  skill. Local: `/Users/anurag/kafka/fleet/skills/browser-testing/SKILL.md` on
  macOS or `/home/anurag/fleet/skills/browser-testing/SKILL.md` on Linux. GitHub:
  https://github.com/anuragts/fleet/blob/main/skills/browser-testing/SKILL.md.
- Attach screenshots with the `ui-screenshots` skill. Local:
  `/Users/anurag/kafka/fleet/skills/ui-screenshots/SKILL.md` on macOS or
  `/home/anurag/fleet/skills/ui-screenshots/SKILL.md` on Linux. GitHub:
  https://github.com/anuragts/fleet/blob/main/skills/ui-screenshots/SKILL.md.
- Check edge cases, interrupted interactions, and cleanup.
- Add tests only for essential behavior when requested.
- Avoid a test for every file or implementation detail.
- Do not introduce unnecessary mocks or test infrastructure.
- Separate failures that already existed on the PR branch from ones you caused.
  Report any check you could not run. Never imply it passed.

## 10. Scope and discipline

- Review the complete PR diff against its base branch.
- Follow existing project conventions and `AGENTS.md`.
- Preserve unrelated work and avoid unrelated refactors.
- Do not change public APIs unless necessary.
- Do not commit or push unless explicitly requested.

## Final review

Rate the implementation out of 10 for each category, before and after:

| Category | Before | After | Reason if below 10 |
| --- | --- | --- | --- |
| Feature organization | | | |
| Simplicity | | | |
| Readability | | | |
| Component boundaries | | | |
| React lifecycle | | | |
| State management | | | |
| Type safety | | | |
| Design-system compliance | | | |
| Performance | | | |
| Accessibility | | | |
| Maintainability | | | |
| Extensibility | | | |

For every category below 10, explain the concrete reason and implement the
improvement where justified. Then review your own changes again and remove any
complexity the refactor introduced.

Be critical. Do not give a 10/10 unless the implementation genuinely deserves
it. Do not chase a perfect score through unnecessary abstractions, artificially
reduced line counts, or hidden effects. An honest 8 with a reason is a valid
result.

## Report

Provide:

- Before and after architecture
- Changes made and their rationale
- Before and after quality scores
- Verification results
- Remaining limitations
- A [Hostplan](https://github.com/anuragts/hostplan) review link. Use the
  `hostplan` skill when it is installed. If publishing fails, say so and put the
  full review in the chat.
