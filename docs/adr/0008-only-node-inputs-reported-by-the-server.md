---
id: ADR-0008
title: Use only node inputs that the server reports in /object_info
status: proposed
date: 2026-12-14
supersedes:
superseded-by:
scope: ["Packages/ComfyKit/Sources/ComfyKit/**"]
enforced-by: []
revisit-when: Lightbox requires a minimum ComfyUI version.
---

# Use only node inputs that the server reports in /object_info

Documented retroactively: the rule is already in effect in the code.

## Context

ComfyUI servers differ in version and installed node sets. An unknown linked input makes older servers fail.

## Decision

Lightbox uses only node inputs that the server reports in `/object_info` (example: `ComfyCatalog.controlNetTakesVAE`). Nodes with many inputs (`FaceDetailer`, `IPAdapterAdvanced`) are created with `defaultsFrom: catalog`; only the inputs that matter are set.

## Rejected alternatives

- None.

## Consequences

- Positive: Works with older and differently equipped servers.
- Cost: Every new input needs a catalog lookup and a test with the trimmed `Fixtures/object_info.json`.

## For agents

- Before setting an input, check (through the catalog) that `/object_info` reports it; otherwise leave it out.
- For nodes with many inputs, use `defaultsFrom: catalog` and set only the ones needed.
- Test new cases against `Fixtures/object_info.json`.

## Sources

`CLAUDE.md` → *ComfyUI*.
