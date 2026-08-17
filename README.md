# Qwen3.8 27B 4-bit on a Mac

Serve `mlx-community/Qwen3.8-27B-4bit` with vLLM Metal, then connect Codex, Claude Code, or OpenCode.

Tested on an M5 Pro Mac with 64 GB unified memory. The model, APIs, tool parser, all three harnesses, and every server profile below have started successfully. The 256K profile has startup/capacity proof, not a full 256K prompt run.

## Install

Requirements: Apple Silicon, macOS, native arm64 Python 3.12, and about 25 GB free disk space.

Install vLLM Metal with its official installer:

```bash
curl -fsSL https://raw.githubusercontent.com/vllm-project/vllm-metal/main/install.sh | bash
```

The first server start downloads the model. To download it ahead of time:

```bash
~/.venv-vllm-metal/bin/hf download \
  mlx-community/Qwen3.8-27B-4bit \
  --revision 3e6447f082e89cc7f0bc6e5441afd38dfce760ff
```

This uses Hugging Face's normal user cache, usually `~/.cache/huggingface/hub`. Model files are not stored in this repository.

Download the pinned Froggeric v22.1 chat template:

```bash
~/.venv-vllm-metal/bin/hf download \
  froggeric/Qwen-Fixed-Chat-Templates \
  chat_template.jinja \
  --revision 7126c90ca63673c674bae367f8ca23e084f50fcf \
  --local-dir ~/.cache/qwen3.8-vllm-metal/froggeric-v22.1
```

`serve.sh` uses this cached template by default. It is not copied into the repository. To test another template, set `CHAT_TEMPLATE=/path/to/chat_template.jinja`.

## Start

Choose the context size directly:

```bash
./scripts/serve.sh 64k
```

| Profile | Context | Concurrent sequences | Batched tokens | Use |
| --- | ---: | ---: | ---: | --- |
| `8k` | 8,192 | 2 | 4,096 | Smoke test |
| `32k` | 32,768 | 8 | 8,192 | Many shorter requests |
| `64k` | 65,536 | 4 | 8,192 | Default for coding agents |
| `128k` | 131,072 | 2 | 4,096 | Large repository context |
| `256k` | 262,144 | 1 | 4,096 | Maximum model context |

All profiles use `--gpu-memory-utilization 0.75`. On this Mac, 64K retained enough KV capacity for four full contexts with about 8.9 GB Metal headroom. The 256K profile reported a 365,295-token KV cache and about 8 GB headroom.

Check the server:

```bash
curl http://127.0.0.1:8000/health
curl http://127.0.0.1:8000/v1/models
```

## Harnesses

The example client configs assume the default 64K profile.

### Codex

```bash
mkdir -p .runtime/codex
cp examples/codex/config.toml .runtime/codex/config.toml
CODEX_HOME="$PWD/.runtime/codex" VLLM_API_KEY=dummy codex
```

Codex may warn that its internal model catalog does not know `qwen3.8-27b`; verify `/v1/models` and the server log rather than treating that metadata warning as a reroute.

### Claude Code

```bash
./examples/claude-code/run.sh
```

### OpenCode

```bash
OPENCODE_CONFIG="$PWD/examples/opencode/opencode.json" \
opencode "$PWD" --pure --model vllm/qwen3.8-27b
```

The examples use dummy credentials only because the server binds to `127.0.0.1` and has no API key.

## Settings used for measurements

For repeatable speed measurements use temperature `0`, top-p `1`, seed `0`, and a fixed output length with `finish_reason=length`.

The checkpoint's normal generation defaults are temperature `1.0`, top-p `0.95`, and top-k `20`. Those are model defaults, not proven best agent settings.

Measured short-request output rates on this Mac were 16.4 tokens/s for one request, 47.1 tokens/s for four concurrent requests, and 52.85 tokens/s for eight. A batched-token cap of 8,192 was about 2% faster than 4,096 in the tested four-request prefill workload. Raising it to 16,384 consumed much more temporary memory without improving the eight-request result.

Prefix caching stays off for this hybrid GDN model. Speculative decoding stays off because its benefit is workload-dependent and it requires a separate greedy-only comparison.

## Agent Skill

The self-contained skill is in `skills/run-qwen38-vllm-metal`:

```bash
ln -s "$PWD/skills/run-qwen38-vllm-metal" ~/.codex/skills/run-qwen38-vllm-metal
```

## Sources

- [vLLM Metal installation](https://docs.vllm.ai/projects/vllm-metal/en/latest/installation/)
- [vLLM Metal configuration](https://docs.vllm.ai/projects/vllm-metal/en/latest/configuration/)
- [Supported model matrix](https://github.com/vllm-project/vllm-metal/blob/main/docs/supported_models.md)
- [Qwen3.8 27B 4-bit checkpoint](https://huggingface.co/mlx-community/Qwen3.8-27B-4bit)
- [Froggeric Qwen fixed chat templates](https://huggingface.co/froggeric/Qwen-Fixed-Chat-Templates/tree/7126c90ca63673c674bae367f8ca23e084f50fcf)

MIT licensed. The Froggeric template is Apache-2.0; model weights and dependencies retain their own licenses.
