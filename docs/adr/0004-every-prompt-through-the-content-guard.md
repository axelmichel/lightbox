---
id: ADR-0004
title: Every text sent to ComfyUI goes through compose() and the content guard
status: proposed
date: 2026-12-14
supersedes:
superseded-by:
scope: ["Packages/LightboxCore/Sources/LightboxCore/Compose.swift", "Packages/LightboxCore/Sources/LightboxCore/Guard.swift", "Packages/LightboxCore/Sources/LightboxCore/StyleModifier.swift", "Packages/LightboxCore/Sources/LightboxCore/Enhance.swift", "Packages/LightboxCore/Sources/LightboxCore/Ollama.swift", "Packages/LightboxUI/Sources/LightboxUI/GraphSend.swift", "Packages/LightboxUI/Sources/LightboxUI/GenerationModel.swift"]
enforced-by: ["test:GuardTests", "test:GraphSendTests", "test:graphRunsOnTheServer"]
revisit-when: never without an explicit decision by the maintainer
---

# Every text sent to ComfyUI goes through compose() and the content guard

Documented retroactively: the decision is already in effect in the code.

## Context

Lightbox generates images from text. Images of children are allowed, sexualising minors never is. Text arrives through several paths: the prompt field, styles, recipes, the editor's editing functions, node editor workflows and the prompt helper using Ollama.

## Decision

Every prompt runs through `compose()`, which calls `ContentGuard.check`. There is no way to build a `GenerationRequest` from user text without `compose()`. Node editor workflows are sent only through `GraphSend.prepare`, which checks every text including LoRA names and adds the enforced negatives. The prompt helper only writes a suggestion; Ollama output never goes to ComfyUI directly.

## Rejected alternatives

- **Check only the prompt field** – would be bypassed through free text nodes in the graph (plan, section 9, risk of the guard being bypassed through free text nodes).

## Consequences

- Positive: One checkpoint instead of many; tests cover both directions.
- Cost: Every new send path (variants, upscale with refine, export) has to go through the same path on purpose.

## For agents

- Do not introduce a code path that sends text to ComfyUI without `compose()` or `GraphSend.prepare`.
- Change term lists only with tests in both directions (blocked and allowed).
- Never adopt or send Ollama output automatically.
- Always report changes in this area as high risk and ask before committing.

## Sources

`CLAUDE.md` → *Content guard*; `docs/NODE_EDITOR_PLAN.md` → 4.4, 9; `GuardTests.swift`, `GraphSendTests.swift`.
