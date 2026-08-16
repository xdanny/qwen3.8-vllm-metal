# Troubleshooting

## `No Metal device available` during a restricted agent run

Some sandboxed or headless macOS shells cannot expose the Metal device. This is an execution-context failure, not proof that an Apple Silicon host lacks a GPU. `scripts/doctor.sh` therefore reads package metadata without importing the Metal backend. Retry the actual server launch from a normal Terminal window or an approved host execution context.

## Installer reports x86_64

Run `python3 -c 'import platform; print(platform.machine())'` and `file "$(which python3)"`. Both must indicate arm64. Switch to native Python 3.12 and reinstall the isolated environment.

## Startup memory error

Use the smoke profile, quit memory-heavy apps, and lower context/concurrency before raising the budget:

```bash
MAX_MODEL_LEN=4096 MAX_NUM_SEQS=1 MAX_NUM_BATCHED_TOKENS=2048 \
GPU_MEMORY_UTILIZATION=0.72 ./scripts/serve.sh smoke
```

If 4-bit still does not fit safely, use a smaller supported model. Do not set the budget to 1.0 on a desktop OS.

## First model download stops changing

Check the partial files rather than relying only on the progress bar. If every shard's size and modification time remain unchanged for several minutes, stop the server and retry with Hugging Face's standard HTTP path; the cache preserves completed files:

```bash
HF_HUB_DISABLE_XET=1 HF_HUB_DOWNLOAD_TIMEOUT=120 ./scripts/serve.sh smoke
```

Do not start several retries concurrently. They can create multiple large temporary shard files. An authenticated `HF_TOKEN` can improve Hub rate limits, but never add it to the repository or shell examples.

## Model not found

Compare `--served-model-name`, the ID from `/v1/models`, and the harness request. All must be `qwen3.8-27b`. The Hugging Face checkpoint remains server-side.

## Codex fallback metadata

This means Codex lacks a built-in catalog entry. It does not prove vLLM rejected or replaced the model. Confirm server identity and logs. Keep `model_context_window` explicit, and do not use `model_reasoning_effort` as a Qwen tuning control without provider evidence.

## Claude Code reaches Anthropic

Launch through the wrapper and confirm `ANTHROPIC_BASE_URL=http://127.0.0.1:8000` without `/v1`. Set all three tier model variables because Claude Code may select any tier internally.

## OpenCode cannot resolve the provider

Confirm its version and schema. The included config matches the stable v1 `provider` shape. OpenCode v2 documentation uses `providers` plus a native compatible package. Adapt the example only when the installed version requires it, preserving the `modelID` sent to vLLM. Use `--pure` to separate provider failures from plugin failures.

## Tool calls appear as XML

Confirm the launch includes `--enable-auto-tool-choice --tool-call-parser qwen3_xml --reasoning-parser qwen3`. Current vLLM also registers `qwen3_coder` as an alias. Verify a direct API tool call before debugging the harness.

## Health passes but requests stall

Health is outside the generation loop. Inspect metrics, queued requests, memory pressure, and the server process. Reduce context/concurrency, restart cleanly, and preserve the failed settings.

## Output repeats or never exits

Set a finite client output limit, retain the native chat template, and keep the reasoning parser enabled. Reproduce through a direct API request to separate server/template problems from harness loops.
