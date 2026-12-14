---
id: ADR-0006
title: In the node editor the state is the truth; the graph is a projection with roles
status: proposed
date: 2026-12-14
supersedes:
superseded-by:
scope: ["Packages/ComfyKit/Sources/ComfyKit/WorkflowProjection.swift", "Packages/ComfyKit/Sources/ComfyKit/WorkflowReading.swift", "Packages/ComfyKit/Sources/ComfyKit/WorkflowReconcile.swift", "Packages/ComfyKit/Sources/ComfyKit/WorkflowRoles.swift", "Packages/LightboxUI/Sources/LightboxUI/GraphChange.swift", "Packages/LightboxUI/Sources/LightboxUI/Node*.swift", "Packages/LightboxUI/Sources/LightboxUI/WorkflowsModel.swift"]
enforced-by: ["test:projectionCompilesToTheBuiltGraph", "test:reconcilesBetweenAllKindsOfGraphs", "test:GraphChangeTests", "test:NodeEditingTests"]
revisit-when: Fully decoupled free workflows (plan phase 7) are to stand on an equal footing with coupled ones.
---

# In the node editor the state is the truth; the graph is a projection with roles

Documented retroactively: the decision comes from `docs/NODE_EDITOR_PLAN.md` and has been implemented.

## Context

The configurator and the node editor show the same generation state and are coupled in both directions. The first attempt was a standalone ComfyUI clone without coupling; it never worked and was removed.

## Decision

The state (preset, overrides, extra LoRAs, prompt, size, guides, fix, seed) is the truth for everything that is managed. From it, `compose()`, the request and `WorkflowBuilder` produce the target graph; the document is reconciled with it (`reconciled(with:)`). The document owns only the layout, free nodes and their connections. A change to a managed node in the editor does not change the document; it produces a `GraphChange` that is applied to the state. Managed nodes carry their role in `properties` (`lightbox_role`); free nodes hang on anchors instead of specific nodes.

## Rejected alternatives

- **Standalone editor without coupling** – the old attempt; its only bridge was “Make a Preset”; it never worked and was removed.
- **Both sides change the document directly** – leads to ping-pong between configurator and graph (plan 4.2).

## Consequences

- Positive: Data flows in one direction; reconciling and the way back are pure, tested functions without SwiftUI.
- Cost: Every new setting needs a role, a projection, reading and a `GraphChange`.

## For agents

- Never change managed values directly in the document; always `GraphChange` → state → reconcile.
- New managed nodes get a role in `WorkflowBuilder`; no detection through node types in the editor.
- Logic (geometry, reconciling, the way back) belongs in testable types without SwiftUI, not in views.
- Keep `NodeGraph` the same for the root graph and subgraphs.

## Sources

`docs/NODE_EDITOR_PLAN.md` → 2, 3, 4.1, 4.2, 4.5; `CLAUDE.md` → *Structure* (node editor), *ComfyUI*.
