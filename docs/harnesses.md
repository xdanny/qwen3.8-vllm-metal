# Harness configuration

All examples expect server `http://127.0.0.1:8000`, served name `qwen3.8-27b`, and checkpoint `mlx-community/Qwen3.8-27B-4bit`.

The checkpoint and served name are intentionally different. The served name has no slash because Claude Code's vLLM integration requires that.

## Codex CLI

Codex uses the OpenAI Responses API. [The example](../examples/codex/config.toml) defines a custom provider in a repository-local `CODEX_HOME`:

```toml
model = "qwen3.8-27b"
model_provider = "vllm"
model_context_window = 65536
model_supports_reasoning_summaries = false

[model_providers.vllm]
name = "Local vLLM Metal"
env_key = "VLLM_API_KEY"
base_url = "http://127.0.0.1:8000/v1"
wire_api = "responses"
```

Run `./scripts/run-harness.sh codex`.

The wrapper deliberately avoids `--oss --local-provider lmstudio`: this project talks directly to vLLM. A Codex fallback-metadata warning is a client catalog fact, not proof of a server reroute. Verify `/v1/models` and server request logs separately.

Official Codex configuration supports `responses` as the custom provider wire API. That is why the API smoke test includes `/v1/responses`.

## Claude Code

Current vLLM implements the Anthropic Messages API directly. No proxy is needed:

```bash
ANTHROPIC_BASE_URL=http://127.0.0.1:8000 \
ANTHROPIC_API_KEY=dummy \
ANTHROPIC_AUTH_TOKEN=dummy \
ANTHROPIC_DEFAULT_OPUS_MODEL=qwen3.8-27b \
ANTHROPIC_DEFAULT_SONNET_MODEL=qwen3.8-27b \
ANTHROPIC_DEFAULT_HAIKU_MODEL=qwen3.8-27b \
CLAUDE_CODE_ATTRIBUTION_HEADER=0 \
claude --model qwen3.8-27b
```

Or run `./scripts/run-harness.sh claude`. One-shot prompts disable tools by default. Set `HARNESS_TOOLS=1` to expose only Claude Code's `Read`, `Glob`, and `Grep` tools for a bounded read-only test.

Dummy credentials are acceptable only for a loopback-only server with no configured API key. If you enable authentication, supply the real local key without committing it.

## OpenCode

OpenCode uses Chat Completions here. The project config is [examples/opencode/opencode.json](../examples/opencode/opencode.json).

```bash
OPENCODE_CONFIG="$PWD/examples/opencode/opencode.json" \
opencode --pure --model vllm/qwen3.8-27b
```

Or run `./scripts/run-harness.sh opencode`. `--pure` disables unrelated plugins for a cleaner compatibility test. The example denies edit, shell, and web-fetch permissions while retaining read tools. The wrapper also redirects OpenCode's XDG data, cache, state, and config directories into ignored `.runtime/` storage, isolating the tutorial from the user's normal OpenCode installation.

## Capability matrix

| Harness | Protocol | Direct to vLLM | Tool-call requirement |
| --- | --- | --- | --- |
| Codex | OpenAI Responses | Yes | Responses-compatible structured calls |
| Claude Code | Anthropic Messages | Yes | vLLM translates model calls |
| OpenCode | OpenAI Chat Completions | Yes | OpenAI-compatible structured calls |

The server uses `--enable-auto-tool-choice`, `--tool-call-parser qwen3_xml`, and `--reasoning-parser qwen3`. Current vLLM registers `qwen3_xml` and `qwen3_coder` as aliases of the same parser. If an older pin rejects `qwen3_xml`, retry with `TOOL_CALL_PARSER=qwen3_coder` and record the version.

Read-only tool test:

```bash
./scripts/run-harness.sh codex "Read README.md and report only its first heading."
HARNESS_TOOLS=1 ./scripts/run-harness.sh claude "Read README.md and report only its first heading."
./scripts/run-harness.sh opencode "Read README.md and report only its first heading."
```

## Fair comparison

Use identical repository state and prompts in fresh sessions. Record requested model, advertised model, harness/runtime versions, tool calls, wall time, server token metrics, final diff, and deterministic test result. Agent harnesses differ in system prompts, tool schemas, approval policy, retries, and context packing, so prose-only comparison is misleading.
