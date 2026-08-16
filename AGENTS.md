# Repository guidance

This repository is a tutorial and verification harness for Qwen3.8 on vLLM Metal.

- Keep the default server bound to loopback.
- Treat model checkpoint, revision, served name, and harness alias as separate values.
- Label evidence as upstream-documented, community-reported, locally verified, or unverified.
- Never claim a harness passed unless its live command completed and independent evidence names the expected served model.
- Keep global harness configuration untouched; use the repository examples and wrappers.
- Update `docs/sources.md` when changing a version-sensitive recommendation.
- Run `make verify` before committing.
