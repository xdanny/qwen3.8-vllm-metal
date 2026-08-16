#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "$0")/lib.sh"

failures=0

check() {
  local label="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    printf 'PASS  %s\n' "$label"
  else
    printf 'FAIL  %s\n' "$label"
    failures=$((failures + 1))
  fi
}

echo "Host"
uname -m
sw_vers
system_profiler SPHardwareDataType 2>/dev/null | awk '/Model Name:|Chip:|Memory:/{sub(/^[[:space:]]+/, ""); print}'
echo

check "Apple Silicon arm64" test "$(uname -m)" = "arm64"
check "curl" command -v curl
check "vLLM Metal environment" test -x "${VLLM_BIN:-$HOME/.venv-vllm-metal/bin/vllm}"
check "Codex CLI" command -v codex
check "Claude Code" command -v claude
check "OpenCode" command -v opencode

if [[ -x "${VLLM_BIN:-$HOME/.venv-vllm-metal/bin/vllm}" ]]; then
  "$HOME/.venv-vllm-metal/bin/python" -c 'from importlib.metadata import version; print("vllm " + version("vllm")); print("vllm-metal " + version("vllm-metal")); print("mlx " + version("mlx"))'
fi

if curl --silent --fail "$(server_url)/health" >/dev/null 2>&1; then
  printf 'PASS  vLLM health at %s\n' "$(server_url)"
  curl --silent --fail "$(server_url)/v1/models" | python3 -m json.tool
else
  printf 'SKIP  live server checks; no server at %s\n' "$(server_url)"
fi

exit "$failures"
