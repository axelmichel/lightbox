# Scope Lock — Failure Modes

## Scope sprawl

**Symptom:** User names one surface; the diff touches siblings, shared
layouts, or “consistency” cleanups elsewhere.

**Fix:** Keep `Surface` to what was named. Siblings stay frozen / out of
scope. Edit a shared module only when Active is defined as shared reuse —
and then only that module, not every consumer’s local chrome.

## Duplication instead of reuse

**Symptom:** User asks for one reusable module; similar code is pasted into
several files. Later fixes diverge.

**Fix:** `Reuse: shared <path>`. One module, multiple call sites. If copies
already exist, extract first, then apply Active once.

## Too narrow on copies

**Symptom:** Behavior was duplicated; user asks to change “that control /
that element”; only one copy is patched.

**Fix:** Treat it as shared. Find copies of the pattern; extract or edit the
single source. Accept must hold for every call site that uses it — without
editing unrelated surfaces that do not.

## Too broad on a local ask

**Symptom:** User names one surface; agent mass-edits every similar control
in the product or refactors distant paths.

**Fix:** Keep `Surface` local unless the user asked for a sweep. Prefer
extracting a shared module **used by that surface** over editing unrelated
callers. Ask once if shared vs one-off is unclear.

## Blaming the brief

**Symptom:** After a wrong or huge diff, the agent says the request was
unclear or too ambitious.

**Fix:** Implement the literal Accept line, or ask one binary question.
Never use “ambiguous language” to excuse sprawl or duplication.

## Latest-message thrash

**Symptom:** Each follow-up rewrites a wider area than the last.

**Fix:** New scope card every turn. Frozen list survives. Only Active +
Surface move. Prefer the smallest patch to the last working shared module.
