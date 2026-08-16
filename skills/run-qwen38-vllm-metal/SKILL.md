---
name: run-qwen38-vllm-metal
description: Run, tune, diagnose, and verify Qwen3.8 27B locally on Apple Silicon with vLLM Metal, including its OpenAI-compatible API and Codex, Claude Code, or OpenCode clients. Use for setup, choosing 4-bit versus 8-bit profiles, starting the server, testing tool use, connecting an agent harness, or investigating memory and compatibility failures.
---

# Run Qwen3.8 27B with vLLM Metal

Use the repository containing this skill as the operational source of truth. Locate its root by walking two directories up from this file.

## Workflow

1. Read `references/tuning.md` when selecting a profile or diagnosing memory pressure.
2. Run `scripts/doctor.sh` from the repository root. Do not install or launch anything until the host is Apple Silicon arm64.
3. If vLLM Metal is absent, review `docs/sources.md`, then run `scripts/install-vllm-metal.sh` with the user's approval for the network download.
4. Start with `scripts/serve.sh smoke`. Use the plain `mlx-community/Qwen3.8-27B-4bit` checkpoint unless the user explicitly wants an 8-bit quality comparison.
5. Run `scripts/smoke-api.sh`. Record the requested checkpoint, actual served model name, context limit, and API behavior separately.
6. Read `references/harnesses.md`, then run one harness at a time through `scripts/run-harness.sh codex|claude|opencode`.
7. Move to `balanced` only after the smoke profile is stable. Change one tuning dimension at a time and record the result.

## Guardrails

- Bind to `127.0.0.1` unless the user explicitly requests network exposure and understands that the endpoint has no production authentication.
- Treat 4-bit as the practical default on a 64 GB Mac. Treat 8-bit as a measured comparison, not an assumed improvement.
- Do not begin with maximum context. KV cache grows with context and concurrency; validate 8K before 64K or 128K.
- Run coding agents in a disposable repository or sandbox. A local model endpoint does not make shell and file tools harmless.
- Distinguish a client's displayed model metadata from the checkpoint that vLLM actually loaded.
- Do not claim that a harness forwarded proprietary reasoning-effort controls unless server logs or request capture prove it.
- Preserve failed runs and exact error text in the result log. Do not silently relabel a fallback as a successful local-model run.

## Common Tasks

### Start a short validation run

```bash
./scripts/serve.sh smoke
```

In a second terminal:

```bash
./scripts/smoke-api.sh
./scripts/run-harness.sh codex "Reply with exactly LOCAL_CODEX_OK"
```

### Use the daily profile

```bash
./scripts/serve.sh balanced
```

Override conservatively:

```bash
MAX_MODEL_LEN=32768 MAX_NUM_SEQS=2 ./scripts/serve.sh balanced
```

### Compare 8-bit

```bash
./scripts/serve.sh quality
```

Keep the prompt, sampling settings, context, and harness fixed when comparing. Report memory, time to first token, throughput, completion correctness, and tool-call validity.

### Diagnose a failure

Classify the failure before tuning:

- install or import failure;
- checkpoint or tokenizer failure;
- Metal compilation or memory failure;
- API schema or parser failure;
- harness configuration or tool-execution failure.

Then read `references/troubleshooting.md` and the full guide in `docs/troubleshooting.md`.

## Verification Standard

A complete result includes:

- host chip, memory, macOS, and arm64 status;
- vLLM Metal, vLLM, MLX, and Python versions;
- checkpoint ID and revision when pinned;
- server profile and effective limits;
- `/health`, `/v1/models`, chat, Responses API, and tool-call results;
- each harness command and whether it completed without fallback;
- limitations and any untested paths.

Use `scripts/check_server.py` for a dependency-free endpoint check. Use `scripts/verify.sh` for repository and live API checks.
