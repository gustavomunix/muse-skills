The review of Task @N@ found problems. Read them: @FINDINGS@
Fix ALL Critical, Important, ❌ spec and NOT ADDRESSED items (and failing tests from the orchestrator's suite). Fix Minor items only if trivial and within the brief (@BRIEF@). Do not widen scope. Never `git stash`.
Re-run the covering tests AND the full suite + lint, commit, and APPEND to @REPORT@ a "Fix round" section: per finding what changed, tests, command, output.
Reply only: Status, commits, one-line tests, concerns.
