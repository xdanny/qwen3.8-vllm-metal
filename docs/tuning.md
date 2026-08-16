# Memory and performance tuning

## What the defaults preserve

The launch script keeps these vLLM Metal paths:

- paged attention enabled
- `VLLM_METAL_MEMORY_FRACTION=auto`, so `--gpu-memory-utilization` controls the paged KV budget
- lazy GDN kernels enabled for Qwen3.8's hybrid architecture
- one-step-ahead decode pipeline enabled
- the plugin's `MLX_MAX_OPS_PER_BUFFER=2000` default untouched
- hybrid prefix caching left to current engine behavior

Avoid copying CUDA-oriented tensor-parallel flags onto a single Mac. Apple unified memory and the Metal plugin have different constraints.

## Why 4-bit is the default

`mlx-community/Qwen3.8-27B-4bit` is an official MLX Community conversion of the same base model. Its lower weight footprint leaves much more of 64 GB unified memory for KV state, batching, the harness, and macOS. The tradeoff is quantization error versus 8-bit.

Upstream vLLM Metal explicitly verified the 8-bit checkpoint, not this 4-bit one. The support matrix says other quantizations in the same supported family generally work. This project therefore treats 4-bit support as locally proven only after the live verification passes.

Use `./scripts/serve.sh quality` for an 8-bit paired comparison. Compare task success and deterministic outputs, not tokens per second alone.

## Tune one axis at a time

1. Prove `smoke`.
2. Raise `MAX_MODEL_LEN` while keeping `MAX_NUM_SEQS=2`.
3. Raise concurrency only after the longest expected prompt succeeds.
4. Compare time to first token, decode rate, peak memory, and task success.
5. Keep the smallest profile that satisfies the workload.

`--max-model-len` is the combined prompt-and-output ceiling. A larger ceiling changes cache sizing and admission behavior; it does not improve a short task.

## Profile rationale

| Profile | Rationale |
| --- | --- |
| `smoke` | 8K, two sequences, and 0.75 utilization leave generous first-load headroom. |
| `balanced` | 64K and four sequences fit normal agent work on this 64 GB host while retaining OS headroom. |
| `long` | 128K with two sequences trades concurrency for repository-scale context. |
| `throughput` | 32K with eight sequences favors several shorter independent calls. |
| `quality` | 8-bit at 16K and two sequences constrains the larger checkpoint for paired evaluation. |

On 32 GB, begin below the supplied balanced settings. Community issue evidence shows 27B-class MLX models can fail even at short context when weights and overhead exhaust the Metal budget. Lower context, sequences, and batch size before raising memory utilization.

## Prefix caching

Agent harnesses repeat system prompts, tool schemas, and repository instructions, so prefix reuse is attractive. However, Qwen3.8 is a hybrid GDN model. The vLLM Metal model matrix says upstream vLLM keeps automatic prefix caching off for hybrid/Mamba rows, and the tested smoke startup reported `enable_prefix_caching=False`. This project therefore does not force it on.

If testing it, use the hybrid-compatible `align` mode, compare a separate server process, and verify cache hits from metrics or logs. Hybrid cache block alignment can make short or request-unique prefixes ineffective. Do not infer a hit merely from a faster second request. The wrapper sets `CLAUDE_CODE_ATTRIBUTION_HEADER=0` for prompt stability and older-version compatibility, independently of whether caching is enabled.

## Speculative decoding

Metal speculative decoding requires paged attention, synchronous scheduling, and greedy sampling. Non-greedy requests silently skip drafting, so it is not a safe general harness default.

For a controlled repeat-heavy temperature-zero comparison, append:

```bash
--no-async-scheduling \
--speculative-config '{"method":"ngram","num_speculative_tokens":3,"prompt_lookup_min":2,"prompt_lookup_max":3}'
```

Compare against a separate baseline server process. N-gram drafting can help code completion and structured agent loops, but may add little to free-form text.

## Sampling and reasoning labels

Keep server defaults neutral and set temperature/output limits per task. Do not claim that a Codex `model_reasoning_effort` value changes Qwen decoding unless request logs prove a supported field reached the server and affected generation. Harness metadata and provider controls are different layers.
