---
id: ADR-0001
title: Code lives in local packages with one-way dependencies
status: proposed
date: 2026-12-14
supersedes:
superseded-by:
scope: ["Packages/*/Package.swift", "Packages/ComfyKit/Sources/**", "Packages/LightboxCore/Sources/**", "App/**"]
enforced-by: ["check:forbidden-imports", "Package.swift"]
revisit-when: A feature needs code from both sibling packages that cannot be joined through LightboxUI.
---

# Code lives in local packages with one-way dependencies

Documented retroactively: the decision is already in effect in the code.

## Context

Lightbox is a SwiftUI app for Mac and iPad. The logic for ComfyUI (workflows, compiling, reconciling) and for presets, gallery and content guard should be testable without the UI. The failed first node editor kept its logic in views and had no tests (`docs/NODE_EDITOR_PLAN.md`, section 3, lesson 3).

## Decision

Code lives in the local packages under `Packages/`; `App/` contains only the `@main` entry point. Dependencies point in one direction only: `LightboxUI → ComfyKit, LightboxCore`. ComfyKit and LightboxCore do not use SwiftUI and do not depend on each other; ComfyKit depends on nothing and contains no app-specific code.

## Rejected alternatives

- **Logic in views** – how the old node editor was built; it crashed and had no tests (plan, section 3).

## Consequences

- Positive: ComfyKit and LightboxCore can be tested with `swift test` without the app; geometry, reconciling and the way back of the node editor are plain types.
- Positive: SwiftPM enforces the direction, because undeclared dependencies do not compile.
- Cost: Code that both core packages would need has to go into one of them or into LightboxUI.

## For agents

- Put new code into the matching package under `Packages/`, never into `App/`.
- No `import SwiftUI` in ComfyKit or LightboxCore; do not introduce a dependency between these two packages.
- Nothing Lightbox-specific in ComfyKit; keep extensions there general.
- Do not change `Package.swift` dependencies without asking first.

## Sources

`CLAUDE.md` → *Structure*; `docs/NODE_EDITOR_PLAN.md` → 3 (lessons), 4.3; `Packages/*/Package.swift`.
