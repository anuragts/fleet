---
name: care
description: Score how much care a feature or PR shows on a four-level scale, then recommend specific ways to raise it. Use when the user runs /care, asks for the care level of a PR, or asks how to add more care, craft, or thoughtfulness to a feature. Also use while designing or building UI to choose which level a feature deserves. Recommends without editing code unless asked. For bugs use find-ui-bugs, and for code quality use review-fe-pr.
---

# Care

Care is effort spent on the user's behalf beyond what the ticket asked for.
Someone asks "what is this person trying to do, and what is still in their
way?", then removes it, including the parts nobody will notice.

A feature can have clean code, pass QA, and show no care. Extra features,
decoration, and clever engineering with no user benefit are not care either.

## The levels

| Level | Name | Question | Linear's due date picker |
| --- | --- | --- | --- |
| 0 | Works | Does it do the job correctly? | A standard calendar sets the date |
| 1 | Fits the task | Is this the fastest shape for what people usually do? | A short list offers Tomorrow, End of this week, and In one week, with the resolved date beside each |
| 2 | Understands intent | Can people say it their own way? | Typing "end of quarter" resolves to Wed, 31 Dec |
| 3 | Removes the wait | Can the answer appear without a round trip? | Dates resolve on the client with no network request |
| 4 | Protects everything else | Does this work stay out of the way of the rest of the app? | Matching runs in a web worker, so the main thread stays free |

The Linear column comes from a write-up shared by the user. Treat its
implementation claims as an illustration, not as verified facts about Linear.

Levels 1 and 2 are visible. People feel levels 3 and 4 without being able to
name them.

### Level 0. Works

The baseline. The feature is correct, accessible, and handles loading, empty,
error, and success. Missing pieces here are bugs, not care opportunities. Fix
them before recommending anything higher.

### Level 1. Fits the task

The author questioned the default component and designed for the common case.

- Put the few most likely choices one action away. Keep the general control,
  such as a full calendar, as the escape hatch.
- Show the consequence before commitment, such as the exact date, price, or
  number of affected rows.
- Pick defaults from context the app already has. Do not ask for it again.

Evidence: fewer steps, decisions, or pointer movements for the common path.

### Level 2. Understands intent

The interface does the translation, so the user does not have to learn its
format.

- Accept the forms people naturally type or paste: "7 days", "Feb 9", "$1,200",
  a full URL where an ID is expected.
- Tolerate typos, synonyms, partial words, and different orderings.
- Echo the interpretation before applying it. Show ambiguity instead of guessing
  silently, and say what would work when nothing matches.
- Hint at what is possible, as "Try: 24h, 7 days, Feb 9" does.

Evidence: realistic messy inputs reach the right result.

### Level 3. Removes the wait

The author asked whether the user needs to wait at all, before designing a
loading state.

- Compute on the client when the data and rules are already there.
- Reuse cached data, prefetch on clear intent, and update optimistically when
  rollback is safe and visible.
- Remove duplicate requests and waterfalls.
- Keep the server authoritative for permissions, payments, and shared state.

Evidence: a network trace of the interaction, before and after. Report requests
and milliseconds.

### Level 4. Protects everything else

The feature is a good neighbor. Typing, scrolling, and animation stay smooth
while it works, and it cleans up when it is done.

- Move measured long tasks off the main thread with a web worker, or split them
  up and yield.
- Cancel stale work, so an old result never overwrites a newer one.
- Load heavy code only when needed. Release listeners, timers, and workers.

Evidence: a performance trace under 6x CPU throttle. A worker adds messaging,
bundling, and debugging cost. If the work already fits comfortably inside a
frame, staying on the main thread is the more careful choice.

## Worked example: setting a due date in Linear

Use this to calibrate what each level looks like. Today is Wed, 8 Oct in the
example. The user opens a task's menu and picks "Set due date" (Shift+D).

**Level 0.** A month calendar opens. The user finds the day and clicks it. It
works, and most teams would ship it.

**Level 1.** Linear opens this instead of a traditional calendar:

```text
┌──────────────────────────────────┐
│ Try: 24h, 7 days, Feb 9          │
├──────────────────────────────────┤
│ Custom...                        │
│ Tomorrow              Thu, 9 Oct │
│ End of this week     Fri, 10 Oct │
│ In one week          Wed, 15 Oct │
└──────────────────────────────────┘
```

The author noticed that people think "tomorrow" or "end of this week", not in
grid cells. Each option shows its real date, so nobody has to do the math.
"Custom..." remains for everything else.

**Level 2.** The same input understands natural language:

```text
┌──────────────────────────────────┐
│ end of quarter                   │
├──────────────────────────────────┤
│ Wed, 31 Dec          in 3 months │
└──────────────────────────────────┘
```

The user types the deadline as they would say it. The result shows both the
exact date and the distance, so a wrong interpretation is caught before Enter.

**Level 3.** All of this happens without a network request. Suggestions keep up
with typing because there is no round trip to wait for.

**Level 4.** The fuzzy matching runs in a web worker instead of on the main
thread, which stays free for typing and other urgent UI work.

Notice the order. Each level removes the next thing in the user's way: finding
the day, translating the thought, waiting for the answer, and slowing down the
rest of the app.

### Apply the reasoning, not the date picker

The same questions on an "Invite teammates" form give different answers:

| Level | Invite teammates |
| --- | --- |
| 0 | One email field and a role menu send one invite at a time |
| 1 | One field takes several people, and the role defaults to Member |
| 2 | Pasting `Sam <sam@acme.com>, lee@acme.com` from an email client becomes two recipients, and a malformed address is marked without losing the rest |
| 3 | Existing members are flagged while typing from the member list already loaded. The server still checks on submit |
| 4 | Not applicable. Parsing a few addresses is cheap, so a worker would only add complexity |

## Scoring rules

- Score the interaction, not the whole PR. A large PR may have several.
- The score is the highest level reached with every applicable level below it
  also met. A web worker behind a clumsy form is still Level 0.
- Mark a level "not applicable" with a reason when the interaction has no use
  for it. A delete button has no natural language input. Skip that level when
  scoring.
- Credit care found above the score separately, so good work is not hidden.
- Higher is not always better. Frequency, number of users, and cost of a mistake
  decide the target. A rare admin toggle can stop at Level 1.

## Review a PR

Usage: `/care <PR URL or number> [extra instructions]`

Without an argument, use the open PR for the current branch. If there is none,
use the branch's diff against its base. If there is no diff, ask what to review.

This is a recommendation, not authorization to edit, commit, push, or comment on
GitHub. Implement a recommendation only when the user asks for it.

1. Read the PR description, the complete diff, the repository's `AGENTS.md` or
   `CLAUDE.md`, and the surrounding code. Note the components, cached data, and
   utilities that already exist, because the best upgrades reuse them.
2. Name each user-facing interaction the PR changes. Write one sentence for what
   the user is trying to do and how often they do it.
3. Use the interaction in a browser when it can run. Count the steps, try messy
   input, and watch the network and main thread. Follow the `browser-testing`
   skill. Local: `/Users/anurag/kafka/fleet/skills/browser-testing/SKILL.md` on
   macOS or `/home/anurag/fleet/skills/browser-testing/SKILL.md` on Linux.
   GitHub: https://github.com/anuragts/fleet/blob/main/skills/browser-testing/SKILL.md.
   If it cannot run, score from code and mark levels 3 and 4 as unmeasured.
4. Score each interaction with evidence from `file:line` or observed behavior.
5. Find what blocks the next level, then recommend the smallest change that
   clears it. Continue upward only while the user benefit justifies the cost.
6. Cut weak ideas. Three strong recommendations beat ten generic ones.

Every recommendation must name the user moment it improves, the change and where
it goes, the cost, and how to prove it worked. Reject any suggestion that could
be pasted into an unrelated PR, such as "add animations" or "improve
performance".

For a PR with no UI, apply the same questions to whoever uses it. An API or CLI
shows care through good defaults, tolerant input, errors that say how to recover,
fewer round trips, and no harm to other callers. An internal refactor may have
nothing to score. Say so.

### Report

Start with the verdict in one sentence, then:

| Interaction | Now | Target | Evidence | What blocks the next level |
| --- | --- | --- | --- | --- |

List recommendations by user benefit relative to cost. Use this shape:

> **1. Offer the common dates first (Level 0 to 1, small, Now)**
> Most people set a date within the next week, and today that takes three clicks
> through a calendar. Add Tomorrow, End of this week, and In one week above it in
> `DueDatePicker.tsx`, each with its resolved date. Proof: the common path takes
> one click after opening.

Tag each one Now if it belongs in this PR, or Later if it deserves its own. Do
not state usage claims as facts without data. Label them as assumptions.

Finish with what already shows care and should be kept, what you considered and
would skip, and anything you could not measure. Publish the review with the
`hostplan` skill when it is installed and include the link. If publishing fails,
say so and keep the full review in the chat.

## Use while building

Choose the target level before choosing components, and state it in one line with
the reason. Get Level 0 right, then climb. Levels 3 and 4 are easier to reach
when the logic is a pure function separate from the UI, so start there. Do not
build a worker or cache in advance.

For visual hierarchy, states, motion, and accessibility, follow the
`design-engineering` skill. Local:
`/Users/anurag/kafka/fleet/skills/design-engineering/SKILL.md` on macOS or
`/home/anurag/fleet/skills/design-engineering/SKILL.md` on Linux. GitHub:
https://github.com/anuragts/fleet/blob/main/skills/design-engineering/SKILL.md.
