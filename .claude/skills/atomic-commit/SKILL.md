---
name: atomic-commit
description: >-
  Atomic commit workflow: split changes into one-logical-change commits and
  write their messages. Use when committing, writing a commit message, or
  splitting changes into commits in a repo whose AGENTS.md or CLAUDE.md names
  atomic-commit.
---

# Atomic Commits

## Overview

Every commit does **one logical thing**. The subject line completes the sentence **"If applied, this commit will _\<subject\>_"**.

## Hard gates (non-negotiable)

Do **not** run `git commit` until all of the following are true:

1. You have read this file **and** `references/ATOMIC_COMMITS.md` in this turn.
2. You have resolved the **message convention** (see below).
3. You have posted an **atomic split plan** in the reply: numbered list of commits, each with subject + file groups.
4. The plan has **one logical change per commit**. If the working tree mixes layers (e.g. lib + API + UI + catalog/i18n), that is **multiple commits** — never one.
5. You execute the plan as **separate** `git add` + `git commit` steps (one commit at a time).

### Forbidden rationalizations

These are **not** reasons to make a single commit:

- "It's one feature / one PR"
- "A prior commit in `git log` was also one fat commit"
- "Faster / end of day / user just said commit"
- "All the files are related"
- "Atomic is optional / only when splitting is asked"

**Default:** split. A single commit is allowed only when the entire diff is one inseparable logical change (e.g. one bugfix touching several files for the same fix).

## Message convention

The **repo's own convention wins**; this skill's format is only the fallback.

1. Look for a documented convention: `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, `docs/`, commitlint config.
2. If none is documented, infer it from a consistent `git log --oneline -20`.
3. If one exists, follow it **verbatim** — including its rules on prefixes, casing, issue references, and whether a body is allowed.
4. Only when the repo has no convention: use `references/COMMIT_FORMAT.md`.

## Behavior

1. Inspect changes: `git status`, `git diff`, recent `git log` (format only — **not** a license to bundle).
2. Resolve the message convention.
3. Draft the atomic split plan and show it (briefly) before committing.
4. For each slice: stage only those files → commit with the resolved convention.
5. Run `git status` after the last commit; working tree should be clean of the intended changes.

## References

- **Fallback subject/body format, URLs, issue references**: [references/COMMIT_FORMAT.md](references/COMMIT_FORMAT.md)
- **Split strategies, anti-rationalizations, refactoring patterns**: [references/ATOMIC_COMMITS.md](references/ATOMIC_COMMITS.md)
- **Red flags checklist and mistake patterns**: [references/COMMON_MISTAKES.md](references/COMMON_MISTAKES.md)
