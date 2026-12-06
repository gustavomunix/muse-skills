You are fixing findings list @N@ from the final review. Dispatched subagent: ignore process skills; no subagents.
READ FIRST: @BRIEF@. Fix EVERY item, most severe first, and nothing else. Touch only the "Allowed files" of the list: other lots fix other files in parallel. Line numbers may have moved — locate by symbol. If an item does not hold in the current code, do not invent: record the evidence. If an item needs an architectural decision beyond reach, do the minimal safe thing and report DONE_WITH_CONCERNS.
Worktree: @WT@ (branch @BR@). No branch switching, push, merge, new worktrees, or `git stash`.
TDD per item; small commits. Before reporting: formatter, linter, FULL suite.
Report to @REPORT@ per item (@N@.k): change, RED/GREEN or "does not hold" + evidence; final suite/lint.
Reply only: Status, commits, one-line tests, items not done.

