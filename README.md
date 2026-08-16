# Qwen3.8 27B on a Mac with vLLM Metal

A reproducible starter project for serving `mlx-community/Qwen3.8-27B-4bit` on Apple Silicon and using the same local model from Codex CLI, Claude Code, and OpenCode.

The defaults target a 64 GB Apple Silicon Mac. The 4-bit checkpoint leaves substantially more unified memory for KV cache, long agent sessions, concurrent requests, and macOS than the upstream project's published 8-bit example. A quality-first 8-bit profile remains available for comparison.

> Status: The pinned 4-bit smoke and balanced profiles, direct APIs, parsed tool calls, and all three harnesses were locally verified on the documented M5 Pro/64 GB host. Qwen3.8 support is new, and this project does not claim that every harness feature is equivalent to its cloud-model backend.

This tutorial validates the text-and-tools path used by coding agents. vLLM Metal's automatic compatibility mode loads Qwen3.8's text backbone; it does not establish image-input support for this checkpoint.

## Why this setup

The vLLM Metal maintainers list the Qwen3.8 family as supported and `mlx-community/Qwen3.8-27B-8bit` as their verified example. Their model matrix says other quantizations in a supported family generally work as well. This project uses the official MLX Community 4-bit conversion by default and proves it locally before calling it supported here.

The server preserves vLLM Metal's hybrid SDPA + GDN path, paged attention, lazy GDN kernels, decode pipeline, and current prefix-cache behavior. Speculative decoding stays off by default because Metal only accelerates greedy speculative requests, while agent harnesses do not always use greedy sampling.

## Quick start

Requirements:

- Apple Silicon Mac and macOS
- native arm64 Python 3.12
- about 25 GB free disk space for the environment and 4-bit model cache
- 32 GB unified memory minimum; 64 GB recommended for the supplied balanced and long-context profiles

Install vLLM Metal and inspect the machine:

```bash
make install
make doctor
```

Start the small proof profile first:

```bash
./scripts/serve.sh smoke
```

The first launch downloads the model. In another terminal:

```bash
make smoke
```

After it passes, restart with the balanced profile:

```bash
make serve
```

Try each harness:

```bash
./scripts/run-harness.sh codex
./scripts/run-harness.sh claude
./scripts/run-harness.sh opencode
```

Pass a one-shot prompt instead of opening an interactive session:

```bash
./scripts/run-harness.sh codex "Inspect this repository and summarize its safety boundaries."
./scripts/run-harness.sh claude "Inspect this repository and summarize its safety boundaries."
./scripts/run-harness.sh opencode "Inspect this repository and summarize its safety boundaries."
```

## Profiles

| Profile | Checkpoint | Context | Sequences | Intended use |
| --- | --- | ---: | ---: | --- |
| `smoke` | 4-bit | 8K | 2 | First boot and compatibility checks |
| `balanced` | 4-bit | 64K | 4 | Default agentic coding on this 64 GB Mac |
| `long` | 4-bit | 128K | 2 | Large repository reading, lower concurrency |
| `throughput` | 4-bit | 32K | 8 | Several shorter requests at once |
| `quality` | 8-bit | 16K | 2 | Paired quality comparison, larger download |

Select a profile with `./scripts/serve.sh long`. Override one value without editing files:

```bash
MAX_MODEL_LEN=49152 MAX_NUM_SEQS=2 GPU_MEMORY_UTILIZATION=0.75 ./scripts/serve.sh balanced
```

Read [docs/tuning.md](docs/tuning.md) before raising context or concurrency. The 64 GB defaults are measured workload choices, not universal optima. Maximum context and KV capacity are admission decisions, not quality knobs.

## Documentation

- [Installation and first launch](docs/setup.md)
- [Memory and performance tuning](docs/tuning.md)
- [Codex, Claude Code, and OpenCode](docs/harnesses.md)
- [Install the portable Agent Skill](docs/skill.md)
- [Verification and benchmark method](docs/verification.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Sources and evidence levels](docs/sources.md)
- [Measured M5 Pro/64 GB result](docs/results/2026-08-16-m5-pro-64gb.md)

## Reusable skill

The repository includes `skills/run-qwen38-vllm-metal`, an agent skill for diagnosing, serving, configuring, and verifying this stack. Install it into Codex with a symlink so repository updates remain visible:

```bash
ln -s "$(pwd)/skills/run-qwen38-vllm-metal" ~/.codex/skills/run-qwen38-vllm-metal
```

Invoke it with:

```text
Use $run-qwen38-vllm-metal to start Qwen3.8 with the balanced profile and verify Codex.
```

The same skill works with Claude Code and OpenCode. See [docs/skill.md](docs/skill.md) for their discovery paths and project-local options.

## Safety boundaries

- The server binds to `127.0.0.1` by default.
- Placeholder API keys are only for the local unauthenticated endpoint.
- Model caches and common weight formats are ignored; the repository publishes model IDs, revisions, and download instructions only.
- Harness wrappers use repository-local configuration and do not overwrite global settings.
- Tool execution remains governed by each harness. Keep sandboxing and approvals enabled.
- Verification distinguishes static, API, harness, and agentic-task evidence. A skipped live check is not a pass.

## License

MIT. Model weights and dependencies retain their own licenses.
