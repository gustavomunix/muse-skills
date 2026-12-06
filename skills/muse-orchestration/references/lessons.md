# Lessons from the first run (TidalGPUI audit v1, 2026-11-30/12-01)

Scale: 40 audit IDs + 4 mid-run requests; 34 planned tasks + 4 wave-4 tasks + 7 fix lots; ~150 Muse sessions; tests 1,173 → 1,312; 236 files, +26.6k/−3.1k; ~11 h wall clock incl. a 4 h usage-limit stop.

## What worked
- Parallel lots partitioned by file in isolated worktrees: 8 lots, 28 tasks in ~1h40; merges auto-resolved.
- Recon before plan (5 parallel read-only Muse runs, 3–6 min each) gave file:line + root cause; the plan was decision-complete without the orchestrator reading code.
- Briefs extracted from the plan + "do only your brief": no meaningful scope invasion.
- Resuming the same implementer session for fixes: 9/11 rounds closed on the first try.
- `target/` seeded by reflink: worktrees build in seconds.
- File ledger survived a 4 h interruption; exact resume.
- Model escalation only when stuck: a lot stalled twice on Spark, Wonder fixed it in 14 min.
- Independent final review on the strongest model found 4 Critical that per-task reviews missed.

## What went wrong → what this skill now does
| Failure | Root cause | Now |
|---|---|---|
| Audio-cache regression merged | implementer ran only the filtered test; reviewer runs nothing | driver runs the full suite after every implementation/fix |
| Reviewer said CLEAN with a red suite | reviewer ignored the instruction | red suite forces VERDICT=OPEN in the driver |
| Animated cover never worked | fake fixture already in the "easy" format | demand real-format fixtures for network/media code |
| Cache fix incomplete | fake fetch returned the whole file in one read | tests must consume like the real reader (misaligned chunks) |
| "Clone TaluneCore" became "follow its principles" | plan paraphrased the request | literal requests stay literal in the spec |
| Recon report truncated | large single write | write in < 3 KB appends; check `wc -c` / "truncated" |
| Agent used `git stash` | shared stash stack | forbidden in templates |
| Cross-lot breakage (dead constant, 2 tests) | lot A changed behavior lot B's tests pinned | merge incrementally; one integration fix round |
| Flaky timing tests under load | ordering asserts across threads, fixed 3 s waits | rerun 3× isolated before blaming; fix the race, not the timeout |
| Editing the driver while it ran | bash reads scripts lazily | edit a copy, then `mv` |
| 5 h usage limit hit in final review | 6 large reviewers + triage back to back | 2–3 reviewers, early in the usage window |
| Deleting old remote branches blocked by permissions | outward/destructive action | report with exact command; never work around |

## Next improvements
1. Driver also checks `git diff --name-only` against the brief's allowed files.
2. Per-task reviewer one tier above the implementer.
3. Live smoke test against the real service as a planned task.
4. Concurrency by RAM/CPU (MAX_LOTS) — done in onda.sh.
5. Triage written directly in the driver's findings format.
