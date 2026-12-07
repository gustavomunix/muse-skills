# muse-skills

[![skills.sh](https://skills.sh/b/gustavomunix/muse-skills)](https://skills.sh/gustavomunix/muse-skills)

Skills for delegating code work to [Muse Code](https://dev.meta.ai/docs/muse-code.md) from any coding agent that reads `SKILL.md` (OpenCode, Claude Code, Codex, Muse, and others).

## Install

```bash
npx skills add gustavomunix/muse-skills
```

Or install one skill at a time:

```bash
npx skills add gustavomunix/muse-skills --skill muse-code
npx skills add gustavomunix/muse-skills --skill muse-orchestration
```

Add `-g` to install globally instead of into the current project.

## Skills

| Skill | Use when | Install page |
|---|---|---|
| [`muse-code`](skills/muse-code/SKILL.md) | One bounded task should be delegated to a Muse agent with `muse exec` — implement, review, debug, in a disposable worktree. | https://skills.sh/gustavomunix/muse-skills/muse-code |
| [`muse-orchestration`](skills/muse-orchestration/SKILL.md) | A large multi-item job should be planned by an orchestrator and executed by Muse agents in parallel worktrees, with suite gates, review, fix loops, merge and cleanup. | https://skills.sh/gustavomunix/muse-skills/muse-orchestration |

## Billing and harness routing

A Muse Code subscription works **only through the `muse` CLI** — the key connected at onboarding is not a Model API key. These skills therefore call `muse exec` from whichever harness you are using (OpenCode, Claude Code, Codex, anything with a shell). Only pay-as-you-go `MODEL_API_KEY` keys can be configured directly as a provider in a third-party harness. `muse exec` works in both modes.

See [`skills/muse-code/references/harness-and-billing.md`](skills/muse-code/references/harness-and-billing.md) for the exact OpenCode/Codex/Claude Code provider configs, protocol surfaces and guardrails.

Prefer MCP tools when the harness has them: the execution server lives at [`gustavomunix/muse-mcp`](https://github.com/gustavomunix/muse-mcp) (these skills decide *when* to delegate; the server executes). Install once per machine — `opencode mcp add --global muse -- node <checkout>/dist/index.js` — and the agent uses `muse_exec` et al. instead of raw shell.

## Requirements

- The `muse` CLI on `PATH` (`muse --version`).
- Credentials: `META_API_KEY` in the environment for CI, `muse auth set`, or a browser sign-in.
- Check real model IDs with `muse exec --list-models` before writing a command.
- Check allowance with `muse usage`; pin `--contributor-mode off` on headless runs for reproducibility.

`muse-code` starts headless runs with `--disable-approval` (no prompts, sandbox kept) inside disposable git worktrees. When a task needs to write `.git`, it asks which posture to use: keep the sandbox, or let the user explicitly choose `--yolo` (no approval, no sandbox, workspace trusted). `muse-orchestration` defaults to `--disable-approval` too (sandbox kept); set `MUSE_MODE=--yolo` when implementing agents must commit in their worktrees (the sandbox keeps `.git` read-only) — always disposable worktrees. Never apply `--yolo` silently or to a workspace you cannot afford to have modified. Model choice is yours: the driver defaults to the standard `muse-spark-1.3` (set `MUSE_MODEL` to override, e.g. a `-contributor` variant if you accept training-data use) and pins `--contributor-mode off` unless `MUSE_CONTRIBUTOR_MODE` says otherwise.

## Contents

```text
skills/
  muse-code/                  # lean shell delegation skill
    SKILL.md
    references/harness-and-billing.md
  muse-orchestration/         # full orchestration workflow
    SKILL.md
    README.md
    references/muse-cli.md    # verified CLI flag inventory
    references/lessons.md
    scripts/                  # muse-run.sh, lote.sh, onda.sh, brief.sh, review-package.sh
    templates/                # recon, implementer, reviewer, fix and re-review prompts
```

## License

MIT — see [LICENSE](LICENSE).
