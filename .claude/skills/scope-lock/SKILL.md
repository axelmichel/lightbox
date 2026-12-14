---
name: scope-lock
description: >-
  Change-control for implementation: one named change, one surface, reuse
  over duplication, edit the shared abstraction not copies, minimal diffs,
  verify then stop. Use when implementing features, fixing bugs, iterating
  on UI, extracting or changing shared components, or when the user says
  freeze, scope-lock, minimal diff, one thing at a time, reusable, don't
  duplicate, or stop thrashing. Also use in long fix threads where prior
  work must not be reopened.
---

# Scope Lock

## Overview

Every implementation turn does **one named change** on **one surface** (or
one shared abstraction). Prefer **one reusable unit** over copies. Settled
work stays **frozen**. Do not sprawl. Do not duplicate. Do not blame the brief.

## Hard gates (non-negotiable)

Do **not** edit files until all of the following are true:

1. You have read this file in this turn.
2. You have posted a **scope card** in the reply (template below).
3. The scope card names **exactly one** active change.
4. The scope card names the **surface** (one dialog, screen, route, or shared
   module) — not “the app” or an open-ended area.
5. The scope card lists **frozen** items — or explicitly `Frozen: (none)`.
6. The scope card has a one-line **acceptance check**.
7. If the change is UI/behavior that appears in more than one place: the card
   states **Reuse: shared** (edit or extract one module) or justifies **Reuse:
   local** in one line. Default is **shared**.
8. Your planned diff stays inside that surface / that shared module.

Before claiming done:

9. Confirm the acceptance check.
10. **Stop.** Do not start the next change unless the user asks.

### Scope card template

```text
Active: <one change>
Surface: <one dialog | screen | route | shared module>
Frozen: <settled items, or (none)>
Reuse: shared <path> | local <why>
Accept: <one line true when done>
Out of scope: <what you will not touch>
```

### Forbidden rationalizations

These are **not** reasons to widen scope, duplicate, or reopen frozen work:

- "While I'm here / related cleanup / consistency across siblings"
- "I'll copy this into each screen / each caller"
- "Patch only the instance the user mentioned" when they asked for a
  reusable module or shared control
- "Change every consumer" when only one surface was named
- "A full rewrite will be cleaner"
- "User language was ambiguous" (ask one clarifying question or follow the
  literal ask; do not invent a redesign)
- "Latest message overrides freezes" (only explicit unfreeze does)

**Default:** narrow surface + one shared implementation. Unfreeze only when
the user explicitly says to change that item.

## Behavior

1. **Parse freezes** from the user and from prior turns where Accept was met.
2. **Write the scope card** before any edit.
3. **Reuse check** (mandatory when behavior repeats):
   - User asked for one reusable module → create or extend **one** module;
     wire call sites; do not fork N copies.
   - User asked to change an element of shared UI/behavior → change the
     **shared module** (or extract first if copies already exist). Do not
     fix only one copy. Do not sweep unrelated surfaces.
   - Already duplicated? Prefer extract-then-fix over N parallel patches,
     unless the user explicitly wants a one-off.
4. **Minimal patch** for Active on Surface only.
5. **Verify** against Accept.
6. **Stop** and report: what changed, reuse path, how Accept was met, what
   remains frozen.

If Accept fails: fix **only** that failure on the same surface / shared
module. Do not redesign neighbors.

If the user reports a new bug: new Active + Surface; keep Frozen; do not
"also improve" frozen surfaces.

## When to ask (once)

Ask one short question only if Active cannot be acted on without a binary
choice (e.g. shared vs one-off). Do not use questions to reopen frozen work.

## References

- Failure modes: [references/FAILURE_MODES.md](references/FAILURE_MODES.md)
