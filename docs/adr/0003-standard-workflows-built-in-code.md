---
id: ADR-0003
title: Standard workflows are built in code, not from JSON templates
status: proposed
date: 2026-12-14
supersedes:
superseded-by:
scope: ["Packages/ComfyKit/Sources/ComfyKit/Workflow*.swift", "Packages/ComfyKit/Tests/ComfyKitTests/Fixtures/built/**", "Packages/LightboxUI/Sources/LightboxUI/PresetRequest.swift"]
enforced-by: ["test:builtGraphsStayTheSame", "test:projectionCompilesToTheBuiltGraph"]
revisit-when: Template integration is planned in detail; then a new ADR decides how templates and builder relate.
---

# Standard workflows are built in code, not from JSON templates

Documented retroactively: the decision is already in effect in the code.

## Context

Lightbox supports several layouts (checkpoint, split models such as Flux, Flux 2, Z-Image, Anima, Krea 2) with guides, LoRAs and fix passes. The node editor needs a role for every node to couple the configurator and the graph.

## Decision

`WorkflowBuilder` is the only place that knows what a standard graph looks like, and it gives every node a `NodeRole`. `GenerationPreset.request` is the one place where a preset becomes a request. The generated API graphs are recorded in `Fixtures/built` and may only change on purpose. For engines without tuned support there are also template presets made from ComfyUI workflows (phase 8); the builder path stays alongside them for good (assumption A4).

## Rejected alternatives

- **JSON templates for all layouts** – deferred, not rejected: a deeper integration of templates is planned for later (Axel, 2026-12-14). For now the builder stays the path for engines with tuned support.

## Consequences

- Positive: Roles and anchors are created while building; projection and reconciling build on them.
- Positive: Regressions in the graph that is sent show up immediately through `builtGraphsStayTheSame`.
- Cost: Every new engine with its own layout needs code, unless it runs as a template preset.

## For agents

- Build graphs only through `WorkflowBuilder`; do not introduce JSON templates for known engines.
- Re-record `Fixtures/built` only with `RECORD_BUILT=1` and only when the graph is meant to change; say so in the commit.
- `compile(projection(request))` must produce the same graph as `WorkflowBuilder` (test `projectionCompilesToTheBuiltGraph`).

## Sources

`CLAUDE.md` → *ComfyUI*; `docs/NODE_EDITOR_PLAN.md` → 4.2, 4.4, phase 8, assumption A4; `WorkflowRolesTests.swift`.
