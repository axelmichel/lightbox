---
id: ADR-0005
title: The public repo contains no data from a real installation
status: proposed
date: 2026-12-14
supersedes:
superseded-by:
scope: ["Packages/*/Tests/**", "docs/**", "README.md", "tools/**"]
enforced-by: ["check:private-terms"]
revisit-when: The repo becomes private.
---

# The public repo contains no data from a real installation

Documented retroactively: the rule is already in effect.

## Context

`github.com/axelmichel/lightbox` is public. Tests need realistic input (`/object_info`, model and LoRA names, workflows), which would be easiest to take from one's own server.

## Decision

File names, metadata, prompts and images from a real installation, a real server or a real gallery are never committed. Fixtures and tests use invented names that contain only the fragments detection needs. Fixtures generated from a real `/object_info` keep the node definitions; the model lists are replaced by the invented test cases.

## Rejected alternatives

- None.

## Consequences

- Positive: No private information in the public history.
- Cost: New test cases have to be invented; fixtures from the server have to be trimmed before committing.

## For agents

- Before every commit, check `git diff --cached` for real names, addresses, prompts and images.
- Invent new model or LoRA cases and add them to `Fragments` or the fixtures.
- Take fixtures from a real server only with the model lists replaced.
- The pre-commit check `private-terms` blocks terms from the local, untracked list `.agent-kit/private-terms.txt`.

## Sources

`CLAUDE.md` → *Conventions*, *ComfyUI* (`Fixtures/object_info.json`); `docs/NODE_EDITOR_PLAN.md` → 5 (way of working, point 6).
