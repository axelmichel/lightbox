---
id: ADR-0007
title: Workflows belong to a preset and store overrides instead of changing the preset
status: proposed
date: 2026-12-14
supersedes:
superseded-by:
scope: ["Packages/LightboxCore/Sources/LightboxCore/WorkflowStore.swift", "Packages/LightboxCore/Sources/LightboxCore/PresetOverrides.swift", "Packages/LightboxUI/Sources/LightboxUI/WorkflowsModel.swift", "docs/GALLERY_FORMAT.md"]
enforced-by: ["test:WorkflowStoreTests", "test:GraphChangeTests"]
revisit-when: Workflows are to exist without a preset or be shared between presets.
---

# Workflows belong to a preset and store overrides instead of changing the preset

Documented retroactively: the decisions come from the clarification in the node editor plan.

## Context

Values changed in the graph (steps, CFG, sampler …) have to end up somewhere. A preset is used by many images and workflows.

## Decision

Workflows are named entries in the `WorkflowStore` that refer to a preset through `presetID`; there can be several per preset. Preset values changed in the graph are overrides (`PresetOverrides`) in the workflow; the preset stays unchanged, and the configurator offers to apply the overrides to the preset or to reset them. “Standard” is not a stored workflow but is always derived from the preset; the first change in the editor creates a named workflow. When the preset changes, the model part is switched and additions are kept; with a different layout the user is asked. Deleting a preset that has workflows asks first.

## Rejected alternatives

- **Write values from the graph straight into the preset** – rejected in the clarification (plan, section 2, the way back).

## Consequences

- Positive: Presets stay stable; an image can be traced back to preset + overrides.
- Cost: The “effective preset” has to be used everywhere the preset used to be read (`compose()`, request, recipe).

## For agents

- Never write values from the graph into the preset; always store them as `PresetOverrides` in the workflow.
- Wherever a preset is read, use the effective preset (preset + overrides).
- Change the storage format together with `docs/GALLERY_FORMAT.md` and decode older data backward-compatibly.

## Sources

`docs/NODE_EDITOR_PLAN.md` → 2, 4.1, steps 3.2/4.1/4.3, assumption A1, questions F2/F3; `CLAUDE.md` → *Structure* (workflows).
