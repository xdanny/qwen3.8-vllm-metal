# Harness protocol map

| Harness | Protocol | Endpoint setting | Model identity |
|---|---|---|---|
| Codex | OpenAI Responses | `base_url = "http://127.0.0.1:8000/v1"` | `qwen3.8-27b` |
| Claude Code | Anthropic Messages | `ANTHROPIC_BASE_URL=http://127.0.0.1:8000` | tier model variables set to `qwen3.8-27b` |
| OpenCode | OpenAI-compatible | provider `baseURL = "http://127.0.0.1:8000/v1"` | `local/qwen3.8-27b` |

Use `scripts/run-harness.sh` so project-local configuration does not overwrite a user's global configuration. Test one-shot text first, then read-only repository inspection, then tool execution in a disposable repository.

A harness is verified only when the local endpoint was healthy, the requested served name appeared in `/v1/models`, the invocation completed, and no cloud fallback or alternate checkpoint was used.
