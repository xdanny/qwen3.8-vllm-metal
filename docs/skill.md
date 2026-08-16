# Install the reusable skill

`skills/run-qwen38-vllm-metal` follows the portable Agent Skills directory format: a concise `SKILL.md`, on-demand references, and a dependency-free server checker. The same source can be linked into each harness rather than copied and allowed to drift.

From the repository root, install it globally for one or more clients:

```bash
ln -s "$PWD/skills/run-qwen38-vllm-metal" "$HOME/.codex/skills/run-qwen38-vllm-metal"
ln -s "$PWD/skills/run-qwen38-vllm-metal" "$HOME/.claude/skills/run-qwen38-vllm-metal"
ln -s "$PWD/skills/run-qwen38-vllm-metal" "$HOME/.config/opencode/skills/run-qwen38-vllm-metal"
```

Create the parent directory first if it does not exist. Do not overwrite an existing skill with the same ID; inspect and reconcile it.

| Client | Global discovery path | Invocation |
| --- | --- | --- |
| Codex | `~/.codex/skills/<id>/SKILL.md` | Ask to use `$run-qwen38-vllm-metal` |
| Claude Code | `~/.claude/skills/<id>/SKILL.md` | `/run-qwen38-vllm-metal` or a matching request |
| OpenCode | `~/.config/opencode/skills/<id>/SKILL.md` | Load `run-qwen38-vllm-metal` through its skill tool |

For a team repository, place or link the complete skill directory under that client's project-level skills directory. Keep the reference files and checker beside `SKILL.md`; copying only the entrypoint breaks relative resources.

Validate the portable structure:

```bash
make skill-check
```

The validator is dependency-free and runs in CI. Codex's stricter local skill validator was also used when this project was created.

The skill tells agents to begin with the smoke profile, distinguish served identity from client metadata, preserve failed evidence, and avoid claiming that proprietary reasoning controls reached Qwen. It does not grant broader filesystem or shell permissions; the harness sandbox remains authoritative.
