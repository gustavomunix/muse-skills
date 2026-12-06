You are implementing Task @N@ of a larger plan. You are a dispatched subagent: ignore process skills; follow only this request.
READ FIRST your brief: @BRIEF@ — it is your specification, with exact values to use verbatim. Do ONLY what it asks: other agents are changing other files in parallel worktrees; out-of-scope edits cause merge conflicts and waste tokens. If you must touch an unlisted file, touch the minimum and say why in the report.
Worktree: @WT@ (branch @BR@). Do not switch branches, create worktrees, push or merge. NEVER use `git stash` (the stash stack is shared by all worktrees); compare with the base via `git show <base>:<file>` or `git diff`.
Work: TDD (failing test RED → minimal code → GREEN). Iterate with focused tests, then before reporting run the FULL suite, formatter and linter — the orchestrator runs the same suite and any failure becomes a Critical finding. Commit with a clear message per logical step.
You do not dispatch subagents or reviewers. If stuck, stop and report BLOCKED or NEEDS_CONTEXT with exactly what is missing.
Write the full report to @REPORT@ (small appends; check it is not truncated): what changed, files, RED/GREEN commands and outputs, full suite/lint results, self-review findings, concerns.
Reply only (≤ 15 lines): Status DONE | DONE_WITH_CONCERNS | BLOCKED | NEEDS_CONTEXT; commits; one-line test summary; concerns; report path.

