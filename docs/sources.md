# Sources and evidence

Checked 2026-08-16.

## Primary upstream documentation

- [vLLM Metal README](https://github.com/vllm-project/vllm-metal): Qwen3.8 support and the verified 8-bit checkpoint.
- [vLLM Metal model matrix](https://github.com/vllm-project/vllm-metal/blob/main/docs/supported_models.md): Qwen3.5/3.6/3.8 hybrid SDPA + GDN support, other quantizations generally working, and the hybrid-model prefix-cache boundary.
- [vLLM Metal installation](https://docs.vllm.ai/projects/vllm-metal/en/latest/installation/): arm64 Python 3.12 and the installer.
- [vLLM Metal configuration](https://docs.vllm.ai/projects/vllm-metal/en/latest/configuration/): paged KV budgeting, lazy GDN, decode pipeline, and command-buffer defaults.
- [vLLM Metal speculative decoding](https://docs.vllm.ai/projects/vllm-metal/en/latest/speculative_decoding/): greedy-only methods and n-gram tradeoffs.
- [vLLM server](https://docs.vllm.ai/en/latest/serving/online_serving/openai_compatible_server/): Chat Completions, Responses, and served APIs.
- [vLLM Codex integration](https://docs.vllm.ai/en/latest/serving/integrations/codex/): Responses provider configuration.
- [vLLM Claude Code integration](https://docs.vllm.ai/en/latest/serving/integrations/claude_code/): direct Messages routing and environment variables.
- [OpenAI Codex config reference](https://learn.chatgpt.com/docs/config-file/config-reference): custom provider fields and Responses-only wire API.
- [OpenCode local models](https://opencode.ai/docs/models/#local-models): OpenAI-compatible provider configuration.
- [Claude Code skills](https://code.claude.com/docs/en/slash-commands): portable `SKILL.md` discovery and personal/project paths.
- [OpenCode skills](https://opencode.ai/docs/skills): Agent Skills discovery and compatibility paths.
- [MLX Community Qwen3.8 27B 4-bit](https://huggingface.co/mlx-community/Qwen3.8-27B-4bit): default model, Apache-2.0, revision `3e6447f082e89cc7f0bc6e5441afd38dfce760ff` at creation.

## Community boundary evidence

- [vLLM Metal issue #398](https://github.com/vllm-project/vllm-metal/issues/398): 27B-class models exhausting a 32 GB M1 Max budget. Memory boundary evidence, not a benchmark.
- [vLLM Metal issue #420](https://github.com/vllm-project/vllm-metal/issues/420): upstream benchmark command shape using a bounded memory fraction, two sequences, 1024 batched tokens, and vLLM generation defaults. A reproducibility reference, not settings copied unchanged here.
- [vLLM Metal issue #479](https://github.com/vllm-project/vllm-metal/issues/479): a 5-bit Qwen3.6 27B workload with a 90K limit on 36 GB and a reported capacity-wait livelock. Evidence that aggressive context can run and can fail operationally.
- [vLLM Metal issue #482](https://github.com/vllm-project/vllm-metal/issues/482): draft-model speculative decoding was slower in the reported Metal probes, while n-gram drafting helped some repeated greedy workloads. Evidence for leaving speculation opt-in.

## Local evidence policy

Label a setting locally verified only after capturing host chip/memory, checkpoint and served IDs, vLLM/vLLM Metal/MLX/harness versions, exact profile, direct API results, and live harness results. Until those artifacts exist, profile values are documented starting points.
