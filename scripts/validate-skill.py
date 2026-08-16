#!/usr/bin/env python3
"""Dependency-free structural validation for the bundled Codex skill."""

from pathlib import Path
import re
import sys


def fail(message: str) -> None:
    raise SystemExit(f"FAIL  {message}")


root = Path(sys.argv[1] if len(sys.argv) > 1 else "skills/run-qwen38-vllm-metal")
skill = root / "SKILL.md"
if not skill.is_file():
    fail(f"missing {skill}")

text = skill.read_text(encoding="utf-8")
match = re.match(r"\A---\n(.*?)\n---\n", text, re.DOTALL)
if not match:
    fail("SKILL.md must begin with YAML frontmatter")

frontmatter = match.group(1)
fields: dict[str, str] = {}
for line in frontmatter.splitlines():
    if ":" not in line:
        fail(f"invalid frontmatter line: {line!r}")
    key, value = line.split(":", 1)
    fields[key.strip()] = value.strip()

if set(fields) != {"name", "description"}:
    fail("frontmatter must contain only name and description")
if not re.fullmatch(r"[a-z0-9-]{1,64}", fields["name"]):
    fail("name must be lowercase kebab-case and at most 64 characters")
if not fields["description"] or len(fields["description"]) > 1024:
    fail("description must contain 1-1024 characters")
if "TODO" in text:
    fail("SKILL.md contains TODO text")
if not (root / "agents" / "openai.yaml").is_file():
    fail("missing agents/openai.yaml")

print(f"PASS  valid skill: {fields['name']}")
