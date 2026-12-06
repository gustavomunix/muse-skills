# Muse Code — reference for orchestration (verified)

Sources (read in full, 2026-12-01; revisited 2026-12-06): https://dev.meta.ai/llms.txt → muse-code/{extending, agents, configuration, permissions, auth, interactive, session-messaging, workflows, rewind, subscriptions}.md, docs/coding-agents.md and cookbook/{audit-agent-sessions, staged-approvals, subagent-fanout, goal-tracking}.md; plus `muse exec --help` of Muse Code 1.4.25. "NOT DOCUMENTED" = not found on those pages — test before relying on it.

## Billing mode (read first)
A Muse Code subscription works **only through the Muse Code CLI**; the key connected at onboarding is not a Model API key. Drive it with `muse exec` from any harness's shell — never configure the subscription key as a provider in OpenCode/Codex/Claude Code. PAYG keys (`MODEL_API_KEY`) do work in any harness via Model API. `muse exec` works in both modes. `muse usage` reports the 5-hour/weekly allowance; pin `--contributor-mode off` or `MUSE_CONTRIBUTOR_MODE=0` for reproducible headless runs. Full harness configs: `../../muse-code/references/harness-and-billing.md`.

## Auth for scripts
`META_API_KEY` env > stored key (`muse auth set`) > browser session. Headless: `META_API_KEY="$KEY" muse exec "…"`.

## `muse exec` (headless)
| Flag | Notes |
|---|---|
| `--prompt-file <f>` / positional | the task |
| `--model <id>` | list with `muse exec --list-models` (e.g. `muse-spark-1.3-contributor`, `muse-wonder-1.0-contributor`, `muse-wonder-full-1.0-contributor`, `muse-ember-1.0`, `muse-spark-1.2` = default). Wrong id rejected; in agent definitions an unavailable model falls back to the lead's. |
| `--reasoning-effort none…ultra` | default high; Meta provider rejects `none` |
| `--yolo` | no approval + no sandbox + trust workspace. **Needed for agents that commit in a git worktree**: the sandbox keeps `.git`, `.muse`, `.agents` read-only. |
| `--disable-approval` | no prompts, sandbox kept (bubblewrap on Linux; fails closed if inactive) |
| `--disable-sandbox` | approvals kept; forces full network egress |
| `--approval-mode on-request\|untrusted\|never`, `--approval-judge on\|off` | a headless run cannot answer prompts — pick a policy that finishes unattended or the action stays held |
| `--sandbox-network proxy-only\|restricted\|unrestricted` | default proxy-only; older `enabled` still works but is deprecated. Linux needs bubblewrap + non-musl build or every sandboxed command fails |
| `--trust-workspace` | load project AGENTS.md/CLAUDE.md, skills, hooks |
| `-c KEY=VALUE` | per-run setting (JSON value); unknown keys refuse the run. Documented: `agents.execution_capacity` (1–64, incl. root; default 8, `ultra` root 64), `session_retention_days` |
| `--max-model-steps N` | cap; hitting it exits 1 |
| `--json` | JSONL events on stdout |
| `--session-id <uuid>` | documented headless resume: `muse exec --session-id <uuid> "Continue the task."`, same session and cwd. Workspace mismatch is refused unless `--allow-workspace-switch`. `muse resume` is interactive only. |
| `--workspace <path>`, `-w/--worktree off\|create\|existing` | workspace root; Muse-managed session worktree (`muse -w` = worktree from HEAD) |
| `--no-foreign-personal-context` | skip ~/.claude, Codex personal rules/skills |
| `--disable-reminders` | observer agents off (they add token usage) |
| `--no-session-log` | disables resume, export, reattach, peer messaging, workflow recovery — do NOT use in orchestration |
Exit codes: 0 turn completed (not "work correct"), 1 failed/cancelled/step cap, 2 usage, 130/143 signals.

## Settings
`~/.config/muse/settings.json`, must contain `"schema_version": 1`. Keys documented: `tools.web_search.mode` (client|hosted|off), `tools.web_fetch.enabled`, `telemetry.enabled`, `tui.feedback_enabled`, `contributor_mode_enabled`, `session_retention_days`, `permissions.default_profile` (Ask me | Auto-review (default) | Unrestricted | Read-only), `hooks`, `managed_hooks_path`, `runtime_capabilities` (observers), `mcp_servers`, `agents.execution_capacity`. Env: `MUSE_ENABLE_WEB_TOOLS=0`, `MUSE_WEB_SEARCH_MODE`, `MUSE_TRANSPORT_TRACE=1`.

## Sessions, audit, resume
- Logs: `~/.local/share/muse/sessions/YYYY/MM/DD/<session-id>/session.jsonl` (subagents under `…/subagent/<child-id>/`). Append-only.
- Export: `muse export --session <uuid|path/to/session.jsonl> --out x.json [--redacted]` (or `--last`); deterministic, offline. A mid-session export has `session_terminated_abnormally: true`.
- Which model ran: the Custom agents page says `muse export` records the model id per subagent; the audit cookbook shows only `session_build`. Check the export/JSONL of one run before trusting either.
- Resume: `muse resume --last` | `muse resume <uuid>` (interactive; picker needs a TTY). In-flight side effects (an `side_effect_intent` without a terminal record) are reported as unknown, not replayed — the agent must check real state. Duplicate check: `jq -r 'select((.payload.event.kind // "")=="side_effect_intent") | .payload.event.idempotency_key' "$F" | sort | uniq -d` (empty = none fired twice).
- Approval chain: follow `pending_action_id` from `approval.review` to `approval_wait.effect.terminal`; `--yolo` produces no approval records.

## Goals (`/goal`)
Interactive only: `/goal <objective>`, `/goal edit|pause|resume|clear`. A step probe nudges after ~10 model calls without progress; completion passes a requirement-by-requirement audit. Name the oracle in the goal ("Done ONLY when `<test command>` passes"). Headless declaration: NOT DOCUMENTED — in this skill the orchestrator's suite gate plays that role.

## Staged approvals
Compound shell commands are split into stages; read-only allowlist (`ls`, `cat`, `wc`, `grep`…) auto-resolves; `rm -f/-rf` (even under sudo/setsid) holds for review; with `--approval-mode untrusted` any stage without an allow rule holds. Grants: allow once | always allow in this workspace (prefix rule in `approval-policy.json`) | abort. No broad prefixes for interpreters (`python`, `bash`, `node`, `env`, `sudo`, bare `git`…). Deny > prompt > allow.

## Native subagent fan-out (when Muse is the lead)
`muse --subagent-worktree-isolation` + `subagent_spawn(role, objective, worktree_isolation: true)`; tools `subagent_status|send_message (queue|interrupt)|cancel (cooperative)|wait|read_result`. Worktrees in `.muse/worktrees/subagent-v2-*`, detached HEAD, `cleanup_policy: remove_if_clean` → **dirty children are left behind** (the mess found before the first run). Concurrency ≈ cores−2, clamped 4–8. Agent definitions (`--agents` JSON or `.agents/agents/*.md`: `description`, `prompt`, `model`, `effort`, `tools`, `disallowedTools`); override `general-purpose` and `workflow-subagent` or unnamed spawns use the lead's model.
This skill instead keeps the orchestrator outside Muse: one Muse agent per worktree we create (named branches, no hidden fan-out).

## Workflows
JS files saved with `muse workflows save <name> --from ./x.js --scope project` → `.agents/workflows/<name>.js`; `muse workflows list`; `muse workflows recover <run-id> --session <id> --apply`. ≤1,000 children per lifetime, ≤16 active. Headless run and per-child model: NOT DOCUMENTED. Not in every build.

## Session messaging
`/name <name>`; peers on the same machine; headless and `--no-session-log` sessions are not peers → not usable from `muse exec` orchestration.
