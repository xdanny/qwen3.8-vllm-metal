# Tuning decisions

| Goal | Start with | Change next | Stop condition |
|---|---|---|---|
| Prove the stack | `smoke` | Nothing | API and one harness pass |
| Daily coding | `balanced` | Lower context or sequences first | Stable multi-turn work |
| Large repository context | `long` | Raise context in measured steps | Memory pressure or latency is unacceptable |
| Parallel clients | `throughput` | Increase sequences one step at a time | Queueing no longer improves |
| Quantization comparison | `quality` | Keep workload identical to 4-bit | Evidence is sufficient |

Memory pressure is driven by model weights, KV cache, active sequences, and temporary Metal allocations. Reduce `MAX_MODEL_LEN`, then `MAX_NUM_SEQS`, then `MAX_NUM_BATCHED_TOKENS`. Do not tune all three together.

On the measured 64 GB M5 Pro, the checked-in 4-bit profiles use 0.75 memory utilization. `balanced` uses 64K context, four sequences, and 8192 batched tokens; `throughput` uses 32K, eight sequences, and 8192 batched tokens. The latter replaced 16,384 because its activation allowance sharply reduced KV capacity without improving the short-request probe.

For speed comparisons, use temperature 0, top-p 1, seed 0, a fixed output limit, and require length-limited completions. For agent quality, use a repeated task suite and record the checkpoint sampling defaults separately. Never describe a speed probe as a quality benchmark.

These are measured workload choices for one host, not universal optima. Record effective settings and observed behavior for every run.
