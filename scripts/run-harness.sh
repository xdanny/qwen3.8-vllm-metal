#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "$0")/lib.sh"

harness="${1:-}"
if [[ -z "$harness" ]]; then
  echo "Usage: $0 <codex|claude|opencode> [prompt]" >&2
  exit 2
fi
shift

prompt="${*:-}"
root="$(repo_root)"
base="$(server_url)"
model="$(served_model)"
require_server

case "$harness" in
  codex)
    require_command codex
    runtime_home="$root/.runtime/codex-home"
    mkdir -p "$runtime_home"
    cp "$root/examples/codex/config.toml" "$runtime_home/config.toml"
    export CODEX_HOME="$runtime_home"
    export VLLM_API_KEY=dummy
    if [[ -n "$prompt" ]]; then
      exec codex exec --skip-git-repo-check --ephemeral --sandbox read-only "$prompt"
    fi
    exec codex --sandbox workspace-write --ask-for-approval on-request
    ;;
  claude)
    require_command claude
    export ANTHROPIC_BASE_URL="$base"
    export ANTHROPIC_API_KEY=dummy
    export ANTHROPIC_AUTH_TOKEN=dummy
    export ANTHROPIC_DEFAULT_OPUS_MODEL="$model"
    export ANTHROPIC_DEFAULT_SONNET_MODEL="$model"
    export ANTHROPIC_DEFAULT_HAIKU_MODEL="$model"
    export CLAUDE_CODE_ATTRIBUTION_HEADER=0
    if [[ -n "$prompt" ]]; then
      if [[ "${HARNESS_TOOLS:-0}" = "1" ]]; then
        exec claude --print --model "$model" --permission-mode manual --tools "Read,Glob,Grep" --allowed-tools "Read,Glob,Grep" --max-turns 6 --no-session-persistence "$prompt"
      fi
      exec claude --print --model "$model" --permission-mode dontAsk --tools "" --no-session-persistence "$prompt"
    fi
    exec claude --model "$model" --permission-mode manual
    ;;
  opencode)
    require_command opencode
    mkdir -p "$root/.runtime/opencode/data" "$root/.runtime/opencode/cache" "$root/.runtime/opencode/state" "$root/.runtime/opencode/config"
    export OPENCODE_CONFIG="$root/examples/opencode/opencode.json"
    export OPENCODE_DISABLE_AUTOUPDATE=true
    export XDG_DATA_HOME="$root/.runtime/opencode/data"
    export XDG_CACHE_HOME="$root/.runtime/opencode/cache"
    export XDG_STATE_HOME="$root/.runtime/opencode/state"
    export XDG_CONFIG_HOME="$root/.runtime/opencode/config"
    if [[ -n "$prompt" ]]; then
      exec opencode run --pure --model "vllm/$model" --format json "$prompt"
    fi
    exec opencode "$root" --pure --model "vllm/$model"
    ;;
  *)
    echo "Unknown harness: $harness (expected codex, claude, or opencode)" >&2
    exit 2
    ;;
esac
