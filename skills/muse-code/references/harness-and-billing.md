# Muse Code: billing mode and harness protocols

Read in full on 2026-12-06 from https://dev.meta.ai/llms.txt →
`docs/muse-code/subscriptions.md`, `docs/muse-code/auth.md`, `docs/muse-code/extending.md`,
`docs/muse-code/permissions.md`, `docs/coding-agents.md`. Verify against the live docs before
relying on a value — this is a reference, not a guarantee.

## 1. The decision that matters

A Muse Code subscription is a flat monthly rate that works **only through the Muse Code CLI while
signed in with your Meta Model API account**. The API key connected at Muse Code onboarding is
for Muse Code only. The subscription does not make that key a general Model API key.

Pay-as-you-go (PAYG) is billed per token on a Meta Model API key and works in any harness that can
talk to Model API.

| Goal | Use |
|---|---|
| Spend an existing Muse Code subscription from OpenCode / Claude Code / any harness | Call `muse exec` from that harness's shell. Do **not** configure the subscription key as a provider. |
| Drive your own harness directly against Muse Wonder / Spark | PAYG `MODEL_API_KEY` + Model API provider config (section 3). |
| CI, scripts, headless runs in general | `META_API_KEY="$KEY" muse exec ...` works with either billing mode. |

`muse exec` is the universal route: the CLI accepts both the subscription credential and a PAYG key.
An exported `META_API_KEY` takes priority over a stored key, which takes priority over a browser
session. `muse logout` clears the stored key/session but does not unset an exported `META_API_KEY`.

## 2. Subscription details

- Plans: Everyday, High, Power (adds Muse Wonder Full), Maximum. Each has a 5-hour allowance and a
  separate weekly allowance, independent of the monthly billing cycle.
- Check remaining allowance and reset times without a model turn: `muse usage`.
- Contributor mode is on by default for subscriptions; it lets Meta use your content for training.
  Turn it off per run with `--contributor-mode off` or `MUSE_CONTRIBUTOR_MODE=0` (flag wins). On a
  computer with no settings file a headless run has it off; if the file exists but the choice was
  never saved, it can be on. Pin it explicitly for reproducible runs.
- The Contributor mode row does not appear with PAYG, with Zero Data Retention, or when an
  organization manages the setting — in that case the flag and env var have no effect.
- 3D asset creation is included in subscriptions, not in PAYG.

## 3. PAYG provider configs (only with `MODEL_API_KEY`)

Generate the key in the Meta Model API dashboard, export it as `MODEL_API_KEY`, and keep it out of
committed config files. Prefer the agent's credential store over inline keys.

### Protocol surfaces

| Surface | Endpoint | Use with |
|---|---|---|
| Responses | `https://api.meta.ai/v1` (`/v1/responses`) | OpenCode `@ai-sdk/openai`, Codex `wire_api = "responses"`. Replays reasoning across turns. |
| Chat Completions | `https://api.meta.ai/v1` (`/v1/chat/completions`) | Universal OpenAI-compatible fallback `@ai-sdk/openai-compatible`. No reasoning replay. |
| Messages | `https://api.meta.ai` (appends `/v1/messages`) | Claude Code, via `ANTHROPIC_AUTH_TOKEN` (bearer), not `ANTHROPIC_API_KEY`. |

No trailing slash in a base URL. A 404 / "model not found" usually means a wrong model ID or a
trailing slash.

### OpenCode (`opencode.json`)

```json
{
  "provider": {
    "meta": {
      "name": "Meta Model API",
      "npm": "@ai-sdk/openai",
      "options": { "baseURL": "https://api.meta.ai/v1" },
      "models": {
        "muse-spark-1.3": {
          "name": "muse-spark-1.3",
          "reasoning": true,
          "limit": { "context": 1048576, "output": 131072 },
          "modalities": { "input": ["text", "image", "pdf", "video"], "output": ["text"] },
          "options": {
            "reasoningEffort": "high",
            "reasoningSummary": "auto",
            "include": ["reasoning.encrypted_content"]
          }
        }
      }
    }
  }
}
```

`include: ["reasoning.encrypted_content"]` is what carries Muse Spark's reasoning across turns and
compaction. Without it the model loses its own prior reasoning in agentic loops. Restart OpenCode
after a config change; store the key with `/connect`.

### Codex (`~/.codex/config.toml`)

```toml
model = "muse-wonder-1.0"
model_provider = "meta"
model_reasoning_effort = "high"
model_reasoning_summary = "auto"
model_context_window = 1048576
model_supports_reasoning_summaries = true
model_auto_compact_token_limit = 900000

[model_providers.meta]
name = "Meta Model API"
base_url = "https://api.meta.ai/v1"
env_key = "MODEL_API_KEY"
wire_api = "responses"
```

Log out of an OpenAI account first (`/logout`) so the `meta` provider is used. For isolation, point
`CODEX_HOME` at a scratch directory.

### Claude Code (environment variables)

```shell
export ANTHROPIC_BASE_URL="https://api.meta.ai"
export ANTHROPIC_AUTH_TOKEN="$MODEL_API_KEY"
export ANTHROPIC_MODEL="muse-wonder-1.0"
export ANTHROPIC_DEFAULT_OPUS_MODEL="muse-wonder-1.0"
export ANTHROPIC_DEFAULT_SONNET_MODEL="muse-spark-1.3"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="muse-ember-1.0"
export CLAUDE_CODE_SUBAGENT_MODEL="muse-ember-1.0"
export ENABLE_TOOL_SEARCH="true"
```

Pin **every** alias, otherwise Plan Mode or subagent paths fall back to a Claude model the API does
not serve. The Messages adapter is stateless; the client keeps history.

## 4. Headless `muse exec` guardrails (both billing modes)

- Exit codes: `0` turn completed (not correctness), `1` failed/cancelled/step cap, `2` usage error,
  `130`/`143` signals. Gate on your own test command.
- Approvals: `--disable-approval` keeps the sandbox; `--yolo` removes approval and sandbox and trusts
  the workspace, loading its `AGENTS.md`, rules, hooks and skills. Use `--yolo` only in an isolated,
  disposable worktree — a PR/fork checkout's instructions are attacker-controlled.
- `--disable-sandbox` keeps approval but removes file confinement and forces full network egress.
- Sandbox network: `proxy-only` (default), `restricted`, `unrestricted`; `enabled` is deprecated.
- Linux CI needs a working bubblewrap helper and a non-musl build; otherwise sandboxed commands abort.
- Resume: `muse exec --session-id <uuid> ...` (same UUID and cwd); a workspace mismatch needs
  `--allow-workspace-switch`. `muse resume` is interactive only.
- Audit: `muse export --session <uuid|session.jsonl> --out run.json [--redacted]`; deterministic,
  offline, embeds the CLI version. `--yolo` produces no approval records. `--no-session-log`
  disables resume, export, reattach and workflow recovery.
- Cap a run with `--max-model-steps N`; reaching the cap exits 1.

## 5. Skills, hooks and MCP inside Muse Code

- Skills load from built-in, user (`~/.agents/skills`, `~/.claude/skills`, `$CODEX_HOME/skills`),
  project (`<repo>/.agents/skills/<id>/SKILL.md`) and plugin sources.
- `muse skills validate ./my-skill` checks a skill before installing;
  `muse skills install ./my-skill --scope user|project`.
- Hooks live in `.muse/hooks.json` and run **outside** the sandbox — only add commands you have read.
- MCP servers are declared in settings and are **not sandboxed**; connect only trusted servers. A
  required server that fails to start aborts the run; set `mode: optional` to downgrade to a warning.

## Sources

- https://dev.meta.ai/llms.txt (index read 2026-12-06)
- https://dev.meta.ai/docs/muse-code/subscriptions.md
- https://dev.meta.ai/docs/muse-code/auth.md
- https://dev.meta.ai/docs/muse-code/extending.md
- https://dev.meta.ai/docs/muse-code/permissions.md
- https://dev.meta.ai/docs/coding-agents.md
