# Failure classification

1. **Install/import:** confirm arm64 Python 3.12 and rerun `scripts/doctor.sh`.
2. **Checkpoint/tokenizer:** confirm the exact Hugging Face ID, revision, network access, and cache space.
3. **Metal/memory:** retry `smoke`; lower context, sequences, and batch tokens in that order.
4. **API/parser:** call `/v1/models`, then plain chat, Responses API, and tool calling separately.
5. **Harness:** compare its configured protocol, base URL, model name, and environment variables with `references/harnesses.md`.

Capture the earliest causal error rather than only the final client timeout. If a harness displays a model name but the server received no request, treat that as a configuration failure, not a successful local run.
