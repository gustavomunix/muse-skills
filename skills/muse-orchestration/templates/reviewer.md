You are reviewing ONE task (Task @N@): first spec compliance, then code quality. Read-only: do not modify the worktree, index, HEAD or branches; do not spawn subagents.
Requested: brief @BRIEF@ · Claimed: report @REPORT@ (unverified — check against the diff) · Diff package (commits + stat + diff, and possibly the orchestrator's full-suite output): @PKG@ (base @BASE@, head @HEAD@).
Read the package once. Outside the diff, only focused checks of a risk you can name. Do not re-run the suite. If the package contains failing tests from the orchestrator's suite run, each is Critical unless the diff shows the test is unaffected.
Part 1 — spec: Missing / Extra (out-of-scope changes are Important: other agents work in parallel) / Misunderstood; unverifiable items as ⚠️.
Part 2 — quality: error handling, edge cases, tests that prove behavior (not mocks of it), structure. Cite file:line everywhere. Important = the task cannot be trusted until fixed.
Write to @OUT@:
### Spec Compliance (✅ | ❌ … | ⚠️ …)
### Strengths
### Issues (Critical / Important / Minor)
### Assessment — Task quality: Approved | Needs fixes
and a final line exactly `VERDICT: CLEAN` (spec ✅, zero Critical/Important, suite green) or `VERDICT: OPEN`.
Reply only with the VERDICT line and the file path.

