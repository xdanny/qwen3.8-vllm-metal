# Tuning decisions

| Goal | Start with | Change next | Stop condition |
|---|---|---|---|
| Prove the stack | `smoke` | Nothing | API and one harness pass |
| Daily coding | `balanced` | Lower context or sequences first | Stable multi-turn work |
| Large repository context | `long` | Raise context in measured steps | Memory pressure or latency is unacceptable |
| Parallel clients | `throughput` | Increase sequences one step at a time | Queueing no longer improves |
| Quantization comparison | `quality` | Keep workload identical to 4-bit | Evidence is sufficient |

Memory pressure is driven by model weights, KV cache, active sequences, and temporary Metal allocations. Reduce `MAX_MODEL_LEN`, then `MAX_NUM_SEQS`, then `MAX_NUM_BATCHED_TOKENS`. Do not tune all three together.

The checked-in defaults are conservative starting points for a 64 GB Apple Silicon machine, not universal optima. Record effective settings and observed behavior for every run.
