#!/usr/bin/env bash

set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

echo "Static checks"
bash -n scripts/*.sh examples/claude-code/*.sh
mkdir -p .runtime/pycache
PYTHONPYCACHEPREFIX="$root/.runtime/pycache" python3 -m py_compile scripts/*.py skills/run-qwen38-vllm-metal/scripts/*.py
python3 -m json.tool examples/opencode/opencode.json >/dev/null
python3 - <<'PY'
from pathlib import Path

required = [
    "README.md",
    "docs/setup.md",
    "docs/tuning.md",
    "docs/harnesses.md",
    "docs/skill.md",
    "docs/verification.md",
    "docs/troubleshooting.md",
    "docs/sources.md",
    "docs/results/2026-08-16-m5-pro-64gb.md",
    "skills/run-qwen38-vllm-metal/SKILL.md",
]
missing = [path for path in required if not Path(path).is_file()]
if missing:
    raise SystemExit(f"missing required files: {missing}")
print("PASS  required documentation")
PY

python3 - <<'PY'
from pathlib import Path
import subprocess

blocked = {".bin", ".gguf", ".pt", ".pth", ".safetensors"}
tracked = subprocess.check_output(["git", "ls-files", "-z"]).decode().split("\0")
tracked = [Path(path) for path in tracked if path]
weights = [str(path) for path in tracked if path.suffix.lower() in blocked]
oversized = [str(path) for path in tracked if path.is_file() and path.stat().st_size > 5 * 1024 * 1024]
if weights or oversized:
    raise SystemExit(f"repository must not track model/cache artifacts: weights={weights}, oversized={oversized}")
print("PASS  no tracked model weights or oversized cache artifacts")
PY

python3 scripts/validate-skill.py skills/run-qwen38-vllm-metal

if curl --silent --fail "${VLLM_BASE_URL:-http://127.0.0.1:8000}/health" >/dev/null 2>&1; then
  echo "Live API checks"
  ./scripts/smoke-api.sh
else
  echo "SKIP  live API checks; server is not running"
fi

git diff --check
echo "PASS  repository verification"
