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

| Profile | Context | Sequences | Batch tokens | Memory | Rationale |
| --- | ---: | ---: | ---: | ---: | --- |
| `smoke` | 8K | 2 | 4096 | 0.75 | Small first-load and API proof. |
| `balanced` | 64K | 4 | 8192 | 0.75 | Lowest tested round memory fraction that retained capacity for four full contexts, with about 8.9 GB reported Metal headroom. |
| `long` | 128K | 2 | 4096 | 0.75 | Startup-proven repository-scale ceiling with lower concurrency; full 128K execution is not yet benchmarked. |
| `throughput` | 32K | 8 | 8192 | 0.75 | Startup capacity for 8.87 full contexts and measured short-request aggregate throughput. |
| `quality` | 16K | 2 | 4096 | 0.82 | Unverified 8-bit comparison profile; do not treat it as tuned. |

### Why 0.75 and 8192 are the 64 GB defaults

On the measured host, `balanced` at 0.75 allocated 20.51 GB to paged KV, exposed 300,561 vLLM cache tokens, and reported 4.59x theoretical concurrency at the full 65,536-token ceiling. Four full requests require 262,144 tokens, leaving a capacity cushion without the earlier 0.85 profile's roughly 3.1 GB remaining Metal memory.

For four concurrent requests with 2,483 prompt tokens and 64 output tokens each, 8192 batched tokens completed in 31.015 seconds versus 31.665 seconds with 4096: about 2% faster in this small probe. The smaller batch allocated more KV, but the 8192 setting already covered the profile's four full contexts.

For the eight-sequence profile, 16,384 batched tokens increased temporary overhead to 17.84 GB and reduced reported cache capacity to 117,236 tokens, only 3.58 full 32K contexts. Reducing the batch to 8192 restored 290,542 reported cache tokens (8.87 full contexts) and slightly improved the short eight-request probe. Larger prefill batches are therefore not free on unified memory.

`--gpu-memory-utilization` sets a budget; raising it does not make matrix operations faster. Use the lowest setting that admits the required context and concurrency. Re-measure after changing the model, vLLM Metal revision, macOS version, or available memory.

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

## Sampling settings: performance versus agent quality

Use two distinct protocols:

| Purpose | Temperature | Top-p | Seed | Output limit | Interpretation |
| --- | ---: | ---: | ---: | --- | --- |
| Reproducible performance | 0 | 1 | 0 | Fixed; require `finish_reason=length` | Minimizes sampling variance and makes token counts comparable. It does not measure answer quality. |
| Agent/task evaluation | Checkpoint defaults: 1.0 | Checkpoint default: 0.95 | Record it | Task-appropriate | Compare task success, tool validity, and repetitions across several seeds. The checkpoint also supplies `top_k=20`. |

The server reports that the checkpoint's `generation_config.json` overrides vLLM defaults with temperature 1.0, top-k 20, and top-p 0.95. That is the model publisher's default, not a proven optimum for Codex, Claude Code, or OpenCode. The benchmark script sends greedy values explicitly. If using another benchmark client, either pass the same values per request or launch with `--generation-config vllm`; record which policy was used.

Sampling does not change the KV bytes per cached token. Prompt length, generated length, and the number of active sequences determine how much of the cache a run consumes.

## Reasoning labels

Set temperature and output limits per task. Do not claim that a Codex `model_reasoning_effort` value changes Qwen decoding unless request logs prove a supported field reached the server and affected generation. Harness metadata and provider controls are different layers.
