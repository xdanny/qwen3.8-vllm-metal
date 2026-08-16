# Verification and benchmark method

## Evidence layers

1. **Static**: scripts parse, JSON parses, skill validates, and tracked files are present.
2. **API**: the server advertises `qwen3.8-27b` and answers Chat Completions, Responses, and Messages requests.
3. **Harness**: each installed harness completes a one-shot request through its expected protocol.
4. **Agentic task**: each harness edits the same fixture, runs its tests, and produces a reviewable diff.

Passing one layer never implies the next passed.

Run `make verify`. If the server is down, it explicitly marks API checks as skipped. Start the server and rerun for live evidence.

## Harness prompts

Begin without tools:

```bash
./scripts/run-harness.sh codex "Reply with exactly CODEX_HARNESS_OK"
./scripts/run-harness.sh claude "Reply with exactly CLAUDE_HARNESS_OK"
./scripts/run-harness.sh opencode "Reply with exactly OPENCODE_HARNESS_OK"
```

Then use a read-only repository prompt. Set `HARNESS_TOOLS=1` for Claude Code; the other wrappers already expose read capability while denying writes through their checked-in sandbox or permission policy:

```text
Read README.md and docs/tuning.md. Report the default checkpoint, context limit, and two claims the project explicitly refuses to make. Do not edit files or use the network.
```

Finally use a disposable checkout and a tiny tool task:

```text
Add harness-proof.txt containing the served model name and VERIFIED. Run the repository verification command, then summarize the diff.
```

Check the file and command result independently. A model saying it succeeded is not evidence.

## Performance capture

Record `/version`, `/v1/models`, and `/metrics`, plus the exact launch command, Mac chip/memory, model revision, prompt/output tokens, concurrency, time to first token, decode rate, and observed prefix-cache hits.

Pin the model and installer revisions before publishing benchmark numbers. Separate warm-up and measured runs. Start a new server process for each profile so allocator state does not leak between arms.

Run the checked-in probe with:

```bash
./scripts/benchmark.py --label sequential --warmups 1 --runs 3
./scripts/benchmark.py --label concurrent-4 --warmups 1 --runs 8 --concurrency 4
```

It reports end-to-end non-streaming latency, per-request completion-token rate, and aggregate output-token throughput as JSON. `--prompt-repeat` expands the stable prompt for prefill comparisons. It sends temperature 0, top-p 1, and seed 0, and every published comparison should use a fixed output limit with `finish_reason=length`. Save a result deliberately under `artifacts/`; generated artifacts are ignored by default so a machine-specific result is not mistaken for a portable guarantee. The probe does not measure time to first token or task quality.

## What this is not

- A benchmark from one prompt
- Proof that one harness is generally better
- Proof that a reasoning-effort label reached Qwen
- Proof that a client metadata warning means rerouting
- A 4-bit versus 8-bit quality claim without paired tasks
- Proof of image-input support; this tutorial exercises the text-only compatibility path
