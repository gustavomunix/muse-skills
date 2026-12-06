---
name: muse-code
description: Use when a single, bounded code task should be delegated to Muse Code with `muse exec` from any coding agent's shell — implement, review or debug in a disposable git worktree. Covers the subscription-vs-pay-as-you-go routing (subscription works only through the Muse CLI; PAYG works in any harness), verified CLI flags, session resume, `--yolo` safety, and `muse export` auditing. Do not use for large multi-item jobs (use `muse-orchestration`).
---

# Muse Code via shell

Delegate one verifiable task to a Muse agent with `muse exec`. You still decide what "done" means, and you still run the project's own checks.

**Announce:** "Using muse-code to delegate this task to Muse."

## Which billing mode is active?

Decide before writing any command. The two modes reach the model through different transports:

| Mode | Credential | Route |
|---|---|---|
| Muse Code subscription | Meta account sign-in / the Muse Code API key created at onboarding | **Only through the `muse` CLI.** That key is not a Model API key — never put it in OpenCode/Codex/Claude Code as a provider. Call `muse exec` from this harness's shell. |
| Pay-as-you-go | `MODEL_API_KEY` from the Meta Model API dashboard | Any harness, via Model API (`https://api.meta.ai/v1` OpenAI-compatible or `https://api.meta.ai` Messages). |

`muse exec` works in **both** modes, so the CLI route is always safe. The harness-provider route is PAYG-only. Check `muse usage` for subscription allowance and `muse exec --list-models` for real IDs. Full configs: `references/harness-and-billing.md`.

## When to use

- One bounded, checkable task: implement, review, debug or refactor, with a command that proves the result.
- The work can run in a disposable git worktree, so a wrong turn costs nothing.
- You need a headless run you can resume, audit or export.
- You are on a Muse Code subscription and need to use it from a harness the subscription does not support directly.

## When not to use

- Large batches, audits, backlogs or feature sets → use `muse-orchestration`.
- Small edits you can do faster in the current session.
- A machine with real credentials where `--yolo` would be unsafe.

## Before you run

1. `muse --version` — must answer.
2. Credential: `META_API_KEY` in the environment (CI), `muse auth set`, or a browser sign-in. An env key wins over a stored key, which wins over a browser session.
3. `muse exec --list-models` — copy a real model ID. Never guess an ID. The documented default is `muse-spark-1.2`.
4. Pin contributor mode for reproducible runs: `MUSE_CONTRIBUTOR_MODE=0` or `--contributor-mode off` (subscriptions default to Contributor mode; a headless run with no settings file has it off, but an existing file with no saved choice may have it on).

## Standard command

Write the prompt to a file so it stays reviewable and resumable:

```bash
muse exec --yolo --model <verified-model-id> \
  --reasoning-effort medium --max-model-steps 80 \
  --contributor-mode off --json --prompt-file "$RUN_DIR/task.md" \
  > "$RUN_DIR/run.jsonl" 2> "$RUN_DIR/run.err"
echo "exit=$?"
```

| Knob | Use |
|---|---|
| `--reasoning-effort low` | mechanical edits and mechanical reviews |
| `--reasoning-effort medium` | normal implementation |
| `--reasoning-effort high` | debugging and adversarial review |
| `--max-model-steps 80` | cap a stuck run; reaching the cap exits 1 |
| `--json` | JSONL event log; read it only when something fails |
| `--prompt-file` | keeps the exact prompt on disk for resume and audit |

Guardrail alternatives to `--yolo`: `--disable-approval` skips approvals but keeps the sandbox; `--disable-sandbox` keeps approvals but removes file confinement and forces full network egress. A headless run cannot answer approval prompts, so pick the posture before starting.

## Resume

```bash
muse exec --yolo --session-id "$UUID" --prompt-file "$RUN_DIR/fix.md" ...
```

Same UUID, same working directory. Get the UUID from the first run or from `muse sessions`. A workspace mismatch is refused unless you pass `--allow-workspace-switch`. `muse resume` opens the interactive UI; it is not a headless surface.

## Verify

- Exit `0` means the turn ended, not that the work is correct — an agent can finish its turn while reporting failing tests.
- Exit `1` means failure, cancellation, or the step cap was reached; `2` is a usage error; `130`/`143` are signals.
- Run the project's own test/lint/build command yourself before accepting the result.
- Read `run.jsonl` only when something is off.

## Safety

- Create the worktree before the run. `--yolo` disables approval and sandbox and trusts the workspace, loading its `AGENTS.md`, rules and skills. On a fork or PR checkout those files are attacker-controlled instructions.
- With the sandbox active, `.git`, `.muse` and `.agents` are read-only. An agent that must commit needs `--yolo` — only in a disposable worktree.
- On Linux the sandbox needs a working bubblewrap helper and a non-musl build; without it, every sandboxed shell command fails as an environment error.
- Never use `--no-session-log`: it removes resume, export, reattach and workflow recovery.
- `--no-foreign-personal-context` skips personal rules/skills from other agents when you want a clean run.

## Audit

```bash
muse export --session "$UUID" --out "$RUN_DIR/<id>.json"
```

The export is deterministic and offline, and embeds the CLI version that produced it. `--yolo` runs produce no approval records.

## Reference

- `references/harness-and-billing.md` — subscription vs PAYG, exact harness provider configs and protocol surfaces.
- `../muse-orchestration/references/muse-cli.md` — full verified flag inventory (Muse Code 1.4.25).
