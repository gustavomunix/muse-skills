You are re-reviewing (Task @N@): give a verdict on each previous finding and inspect only the fix diff. Read-only; no subagents.
Brief: @BRIEF@ · Findings under verification: @FINDINGS@ · Report (fix appended at the end): @REPORT@ · Fix diff package: @PKG@ (base @BASE@, head @HEAD@) — it may include the orchestrator's full-suite output; any failure there is a new Critical.
For each previous Critical/Important/❌/listed item: ADDRESSED or NOT ADDRESSED with file:line. Then NEW Critical/Important problems introduced by the fix diff. Anything else → "Out-of-scope observations" (non-blocking).
Write to @OUT@ ending with exactly `VERDICT: CLEAN` (all addressed, nothing new, suite green) or `VERDICT: OPEN`. Reply only with the VERDICT line and the path.
