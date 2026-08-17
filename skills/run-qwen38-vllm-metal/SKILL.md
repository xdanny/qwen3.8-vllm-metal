---
name: run-qwen38-vllm-metal
description: Run Qwen3.8 27B 4-bit locally on Apple Silicon with vLLM Metal and connect Codex, Claude Code, or OpenCode. Use for starting a context-size profile, checking the local API, or diagnosing basic memory and harness failures.
---

# Run Qwen3.8 with vLLM Metal

Use the repository two directories above this file.

1. Confirm macOS, Apple Silicon, native arm64 Python 3.12, and `~/.venv-vllm-metal/bin/vllm`.
2. Use the README's pinned download command to cache Froggeric v22.1 if it is not already present.
3. Start `scripts/serve.sh 8k` for a first boot or `scripts/serve.sh 64k` for normal coding.
4. Wait for `http://127.0.0.1:8000/health`, then inspect `/v1/models` for served name `qwen3.8-27b`.
5. Use the README command for Codex, Claude Code, or OpenCode.
6. Keep the endpoint on loopback and preserve each harness's sandbox and approvals.

## Profiles

| Name | Context | Sequences | Use |
| --- | ---: | ---: | --- |
| `8k` | 8K | 2 | First boot |
| `32k` | 32K | 8 | Short parallel calls |
| `64k` | 64K | 4 | Default agents |
| `128k` | 128K | 2 | Large context |
| `256k` | 256K | 1 | Maximum context |

All profiles use the pinned 4-bit checkpoint, pinned Froggeric v22.1 chat template, and memory utilization `0.75`. The 256K profile has startup and KV-capacity proof on the documented 64 GB Mac, not a completed full-length prompt.

If startup runs out of memory, choose the next smaller context profile. Treat Codex fallback metadata separately from the model advertised by `/v1/models`; do not claim a reroute or forwarded reasoning controls without server evidence.
