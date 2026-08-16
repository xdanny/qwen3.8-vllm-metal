#!/usr/bin/env bash

set -euo pipefail

repo_root() {
  cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd
}

server_url() {
  printf '%s' "${VLLM_BASE_URL:-http://127.0.0.1:8000}"
}

served_model() {
  printf '%s' "${SERVED_MODEL_NAME:-qwen3.8-27b}"
}

require_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    return 1
  fi
}

require_server() {
  local url
  url="$(server_url)"
  if ! curl --silent --show-error --fail "$url/health" >/dev/null; then
    echo "vLLM is not healthy at $url. Start it with ./scripts/serve.sh balanced" >&2
    return 1
  fi
}
