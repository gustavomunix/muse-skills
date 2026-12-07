---
name: muse-orchestration
description: Use when a large multi-item job (audit, backlog, feature set) should be planned by an orchestrator AI (Claude, Codex, Gemini, any) and executed by Muse Code agents (`muse exec`) in parallel isolated git worktrees, with per-task review, suite gates, fix loops, a final independent review, merge, push and cleanup. Covers exact Muse CLI parameters, lot partitioning, driver scripts and the lessons learned.
---

# Muse orchestration — any AI plans, Muse executes

The orchestrator (you) decides and verifies; Muse agents write and review code. You never write product code yourself: you write specs, plans, briefs, rulings, and you run gates.
Works with any orchestrator that can run shell commands. Process follows Superpowers (brainstorming → writing-plans → subagent-driven-development → final review → finishing-a-development-branch); if those skills are installed, load them too — this skill supplies the Muse execution layer.

**Announce:** "Using muse-orchestration to plan with <you> and execute with Muse agents."

## 0. Ground rules (non-negotiable)

1. Every Muse run declares **model, effort and permission mode in the command**. Never inherit. Verify the ID first: `muse exec --list-models`.
2. One agent = one worktree + one branch + **no subagents** (`-c agents.execution_capacity=1`). Read-only recon may share a checkout.
3. **The orchestrator runs the full test suite** after every implementation and every fix. Agents' "tests pass" and reviewers' "CLEAN" are claims, not evidence.
4. The user's literal words become literal requirements ("clone X" = port X, not "follow X's principles").
5. Everything goes to files (briefs, reports, reviews, ledger). Your context holds conclusions only.
6. Never `git stash` in agents (the stash stack is shared by all worktrees). Never delete a branch/worktree without proving its work is in `main` or saved byte-identical as a patch.
7. Keep artifacts: docs in the repo, the run workspace on disk. Do not delete them at the end unless the user asks.
8. The orchestrator harness never becomes a Muse provider. A Muse Code subscription is CLI-only — every agent run goes through `muse exec` from a shell; only PAYG `MODEL_API_KEY` may be configured directly in OpenCode/Codex/Claude Code. Pin `--contributor-mode off` (or `MUSE_CONTRIBUTOR_MODE=0`) on headless runs and check `muse usage` before launching a large wave.

## 1. Setup

```bash
REPO=$(git rev-parse --show-toplevel)
RUN=<plan-slug>                                   # e.g. 2026-11-30-auditoria-v1
export RUN_DIR=$REPO/.superpowers/sdd/$RUN        # git-ignored workspace (ledger, briefs, reports, logs)
export PLAN_REL=docs/superpowers/plans/$RUN.md    # plan path relative to repo root
export WT_ROOT=$REPO/.muse/worktrees              # must be git-ignored (.git/info/exclude)
cp -r ~/.agents/skills/muse-orchestration/{scripts,templates} $RUN_DIR/   # pin the tooling for this run
cp $RUN_DIR/templates/profile.env.example $RUN_DIR/profile.env  # standard profile: adjust, then:
source "$RUN_DIR/profile.env"   # every lot inherits MUSE_MODEL / MUSE_MODE / MUSE_CONTRIBUTOR_MODE
```
- Integration branch: `git branch feat/$RUN main && git worktree add $WT_ROOT/$RUN feat/$RUN`.
- Baseline: build + full suite on the integration branch; record in the ledger. A red baseline is the user's call.
- Rust on btrfs: seed each worktree `target/` with `cp -a --reflink=always $REPO/target/debug/{deps,build,.fingerprint} <wt>/target/debug/` (seconds, no disk). Other stacks: share caches the same way (node_modules via pnpm store, etc.).
- Dev environment: wrap Muse in it (`DEVSHELL="nix develop $REPO -c"`) so agents inherit toolchains.
- Ledger `$RUN_DIR/progress.md`, first line `# SDD ledger — plan: $PLAN_REL`. Every decision: `Ruling: <what> — <why> — <cost if wrong>`.
- Leftovers from earlier agent runs: save each dirty worktree as a patch (`git add -A -N . && git diff > $RUN_DIR/salvage/<id>.patch`) before anything else.

## 2. Recon (Muse, read-only, parallel)

One recon per domain of the request, `templates/recon-common.md` + a domain brief listing the user's items verbatim with IDs. Output: per item `file:line`, root cause, reference implementation, proposed change with signatures, the test that proves it, size, files touched, and a **file map** at the end (drives lot partitioning).
```bash
$RUN_DIR/scripts/muse-run.sh recon-<domain> <integration-wt> <prompt-file> 200 high
```
Check every report: `wc -c`, `grep -c truncated` (Muse sometimes writes large files truncated — tell it to write in < 3 KB appends). Re-run a narrower recon for anything missing.

## 3. Spec and plan

- Spec `docs/superpowers/specs/$RUN-design.md`: every requirement with a stable ID, a **Decisions** table answering each recon "question for the author" (recommendation + why), out-of-scope, acceptance commands.
- Plan `$PLAN_REL` (writing-plans format): `### Task N:` headings in English (the brief extractor keys on them), each with Files, Interfaces (exact signatures produced/consumed), failing test name + assertions, run commands, commit.
- **Partition into lots by file, not by theme.** Tasks touching the same file → same lot, sequential. Cross-cutting sweeps (comments, tokens, renames, style) → their own final wave. Dependencies across lots → a later wave.
- Global Constraints section: copy rules (i18n catalogs, tokens), package names, test/lint commands, commit format, "do only your brief".
- Preflight table in the ledger: every pair of tasks sharing a file or interface, with a ruling.
- If the user said "plan and execute", do not stop for approval; otherwise present the plan and wait.

## 4. Execute waves

```bash
$RUN_DIR/scripts/onda.sh feat/$RUN "l1-engine:1 2 3" "l2-ui:4 5" "l3-settings:6"     # lots in parallel
$RUN_DIR/scripts/lote.sh l9-video feat/$RUN 29                                        # a single lot
FINDINGS=1 $RUN_DIR/scripts/lote.sh fix-F1 feat/$RUN F1                                # findings mode: brief = $RUN_DIR/fix-wave/F1.md
```
Per task the driver does: brief extraction → implementer (TDD, commits) → **full suite gate** → review package → reviewer → up to 3 fix rounds resuming the **same implementer session** (`--session-id`) with scoped re-review → status line in `$RUN_DIR/lotes/<lot>.status`.
- Suite red after a task → `VERDICT=OPEN` automatically, regardless of the reviewer.
- After 3 rounds still open, or a fix round with no commit → escalate: fresh implementer on a stronger model (`MUSE_MODEL=<next tier>`), with the previous report and the open findings.
- Concurrency: cap simultaneous lots by RAM/CPU (`MAX_LOTS`, default 6); set `CARGO_BUILD_JOBS` (or equivalent) per lot.
- Watch cheaply: read only `lotes/*.status`. Open `logs/<task>.jsonl` (full Muse event log) only when something is off.
- Merge each finished lot into the integration branch at once (`git merge --no-ff`), then run fmt + lint + **full suite on a quiet machine**. A failure in code the lot did not touch → rerun 3× isolated before blaming it (timing tests flake under load).

## 5. Final review and fix wave

- Final whole-branch review by the **strongest available model**, independent of the reviewers used per task: split by area (engine/API, app core, UI shell, pages), plus one reviewer that verifies everything the generated docs raised (implementer concerns, deferred Minors, rulings, recon questions) against the code, plus (if UI work) a parity/text review against the reference product.
- Triage into fix lists `fix-wave/F*.md` with **disjoint "allowed files"**: all Critical/Important + visible UI text; Minor/visual parity → versioned backlog `docs/reviews/$RUN-backlog.md`.
- Run the fix lots with `FINDINGS=1`; merge in the order the triage suggests; expect cross-lot test breakage → one integration fix round.

## 6. Finish

1. `scripts/check` (fmt + lint + full suite) green on the integration branch.
2. CHANGELOG (most critical area first, IDs, and a **live smoke script** — say plainly what was not verified against the real service).
3. Version reusable knowledge: final review reports and fix lists → `docs/reviews/$RUN/`; tooling → `docs/.../tooling/`.
4. Merge into `main` (`--no-ff`), verify `main^{tree}` equals the validated tree, push (only if the user authorized).
5. Cleanup without loss: for each worktree check `git merge-base --is-ancestor <HEAD> main` and `status --porcelain` (dirty → patch saved and byte-identical), then `git worktree remove`; `git branch -d` merged branches. If a deletion is blocked by permissions, report it with the exact command — never work around it.
6. Final message: what shipped, what was not verified, backlog, and **every `Ruling:` line from the ledger with its cost if wrong**.

## Muse parameters (summary — full list in references/muse-cli.md)

| Need | Flag (details: references/muse-cli.md) |
|---|---|
| headless run | `muse exec --prompt-file <f>` |
| exact model / effort | `--model <id>` / `--reasoning-effort low…max\|ultra` |
| which model (`MUSE_MODEL`, default `muse-spark-1.3`) | standard IDs by default; `-contributor` variants let Meta use the run content for training — set `MUSE_MODEL` explicitly (e.g. `muse-spark-1.3-contributor`) to use one |
| contributor mode (`MUSE_CONTRIBUTOR_MODE`, default `off`) | the driver pins `--contributor-mode` on every run for reproducibility |
| approval posture (`MUSE_MODE`, default `--disable-approval`) | sandbox kept by default; `--yolo` (no approval, no sandbox) when agents must commit in their worktrees — disposable worktrees only |
| no subagents | `-c agents.execution_capacity=1` |
| cap a stuck run | `--max-model-steps N` |
| machine-readable audit log | `--json` (JSONL events on stdout) |
| resume the same agent for a fix | `--session-id <uuid>` (same uuid on first and later runs, same cwd) |
| ignore the user's other-agent skills/rules | `--no-foreign-personal-context` |
| model inventory | `muse exec --list-models` |
| export / audit a session | `muse export --session <uuid> --out run.json` |

Exit code 0 means the turn ended, not that the work is right — gate on your own commands.
`--yolo` is required for committing agents in worktrees (the sandbox keeps `.git` read-only). Headless goals are not documented: the suite gate replaces `/goal`. Do not use Muse's native fan-out with worktree isolation for writers — dirty children are left in `.muse/worktrees/subagent-v2-*`.

## Files
- `scripts/muse-run.sh` — one Muse agent with all flags declared.
- `scripts/lote.sh` — the per-task loop for one lot (plan mode or findings mode).
- `scripts/onda.sh` — run lots in parallel with a concurrency cap.
- `scripts/brief.sh`, `scripts/review-package.sh` — task brief extraction and review diff package.
- `templates/` — recon, implementer, reviewer, fix, re-review, fix-implementer prompts, `profile.env.example` (standard env profile).
- `references/muse-cli.md` — Muse CLI and agent-definition reference.
- `references/lessons.md` — what went right/wrong in the first run and the fixes baked into this skill.
