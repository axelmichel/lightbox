# Atomic Commits Reference

Each commit should do ONE logical thing. This makes code easier to review, revert, and understand.

## The Core Principle

**One commit = one logical change**

If your subject line contains "and", you probably need two commits.

```bash
# ❌ Wrong — contains "and"
Refactor auth module and add user preferences endpoint

# ✅ Correct — split into two commits
Commit 1: Refactor auth module for reusability
Commit 2: Add user preferences endpoint
```

## Split Recommendations by Change Type

- **Refactoring** → Always separate from functional changes
- **Bug fixes** → One bug = one commit (even across multiple files)
- **Features** → Split into logical sub-parts (lib, API, UI, wiring/i18n, etc.). **Never** ship an entire multi-layer feature as one commit because it is “one feature” or “one PR”
- **Dependencies** → Group related deps, split unrelated

## Example: Good Split vs Bad Bundle

```bash
# ❌ Bad bundle
Refactor DB pool and add health check endpoint

Changed connection pool to singleton pattern, added
/health endpoint for load balancer checks, updated
error handling.

# ❌ Also bad — “one feature” is not one commit
Add new game (lib + API + UI + catalog in one commit)

# ✅ Good split
Commit 1: Refactor DB connection pool to singleton

Previous per-request pool creation caused connection
exhaustion under high load. Switch to singleton with
configurable pool size.

Commit 2: Add health check endpoint for load balancers

Implements /health endpoint that returns 200 when DB
connection is healthy, 503 otherwise.
```

## Anti-Rationalizations

Don't bundle changes because:

- **"It's one feature / one PR"** — Features with multiple layers are multiple commits
- **"git log has fat commits"** — Past mistakes are not the style guide
- **"It's faster"** — Bundling saves 30 seconds now, costs hours when reverting or bisecting
- **"They're all small"** — Small related layers still split by concern
- **"End of day" / "user said commit"** — Time pressure and the word “commit” do not waive atomic splits

## Gotchas

- **Don't confuse "touches multiple files" with "multiple commits"** — a single logical change can span many files; a multi-layer feature cannot stay one commit
- **When in doubt, split** — easier to squash later than to untangle a bundle
- **Never use interactive rebase (`git rebase -i`)** — agents cannot drive interactive editors; soft-reset + re-commit instead when fixing a bad bundle