---
name: adr
description: Draft a new architecture decision record (ADR) as proposed, or propose replacing an accepted one.
disable-model-invocation: true
---

# ADR

An ADR records one structural decision: why the code is the way it is. Agents read the agents part ("For agents" / "Für Agenten") before touching the ADR's scope. A wrong or vague ADR does more damage than none: agents follow accepted ADRs rigidly.

The tooling is `../agent-skills/kit/bin/adr.py` (relative to the repo root). The repo's `.agent-kit.json` names the ADR folder (default `docs/adr`) and the ADR language (`adr_language`, otherwise `language`; `en` or `de`). Write the whole ADR in that language and use the section headings of the template `adr.py new` creates.

## Hard gates

1. You only ever create ADRs with `status: proposed`. Never set `accepted`, `superseded` or `deprecated`, never run `adr.py accept` or `adr.py supersede`: those are Axel's.
2. Never edit the body of an ADR whose status is not `proposed`. To change a decision, draft a **new** ADR and name the old one in its context section; Axel links them with `adr.py supersede`.
3. Never delete an ADR.
4. Every statement must come from the repo or from what Axel said in this conversation. Where the repo does not say why, or which alternatives were weighed, write *Not documented in the repo. Please add or delete.* (German: *Im Repo nicht dokumentiert. Bitte ergänzen oder streichen.*) Do not invent reasons or alternatives.
5. One decision per ADR. If you find two, draft two.

## When an ADR is worth it

At least one is true: hard to reverse · spans several modules or repos · a real alternative was weighed · someone without the history (human or agent) would ask "why like this?". Not for library details, styling, or anything a linter enforces.

## Steps

1. **Collect context.** The diff or the plan at hand; `python3 ../agent-skills/kit/bin/adr.py for-paths <files>` for the related ADRs (give at most 3–5 of them to yourself as reference, not all); the sources the decision appears in (CLAUDE.md, plans, comments, commits).
2. **Create the file:** `python3 ../agent-skills/kit/bin/adr.py new "<decision as a statement>" --scope "<glob>" ...`. The title states the decision ("X is built from Y"), not the topic ("About X").
3. **Fill the sections** (English headings / German headings):
   - *Context* / *Kontext*: facts only. *Decision* / *Entscheidung*: the rule in one sentence, then at most one short paragraph.
   - *Rejected alternatives* / *Verworfene Alternativen*: only ones that are documented or that Axel named.
   - *Consequences* / *Folgen*: positive and the cost.
   - *For agents* / *Für Agenten*: 3–5 imperative lines an agent can act on. This is the part injected into agent context; keep it concrete (files, functions, commands).
   - *Sources* / *Quellen*: file and section, or commit.
   - Frontmatter: `scope` as narrow as possible (it decides when the ADR is loaded and raises the risk of matching commits); `enforced-by` with `check:<name>` only for checks that exist in `.agent-kit.json`, otherwise `test:<name>` or leave empty; `revisit-when` as a concrete condition.
4. **Enforcement:** if the decision can be checked mechanically (forbidden import, file pair that must change together, path that must not change), propose the matching entry for `.agent-kit.json` (`forbidden`, `escalation.must_change_together`, `escalation.always_high`) in your reply. Do not edit `.agent-kit.json` yourself.
5. **Check and index:** `python3 ../agent-skills/kit/bin/adr.py check` and `adr.py index`.
6. **Stop.** Show the ADR and the proposed enforcement. Do not commit unless Axel says so.
