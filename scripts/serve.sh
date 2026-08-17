#!/usr/bin/env bash
set -euo pipefail

profile="${1:-64k}"

case "$profile" in
  8k)   context=8192;   sequences=2; batch=4096 ;;
  32k)  context=32768;  sequences=8; batch=8192 ;;
  64k)  context=65536;  sequences=4; batch=8192 ;;
  128k) context=131072; sequences=2; batch=4096 ;;
  256k) context=262144; sequences=1; batch=4096 ;;
  *)
    echo "Usage: $0 {8k|32k|64k|128k|256k}" >&2
    exit 2
    ;;
esac

vllm="${VLLM_BIN:-$HOME/.venv-vllm-metal/bin/vllm}"
if [[ ! -x "$vllm" ]]; then
  echo "vLLM Metal not found at $vllm" >&2
  exit 1
fi

model="mlx-community/Qwen3.8-27B-4bit"
revision="3e6447f082e89cc7f0bc6e5441afd38dfce760ff"
chat_template="${CHAT_TEMPLATE:-$HOME/.cache/qwen3.8-vllm-metal/froggeric-v22.1/chat_template.jinja}"

if [[ ! -f "$chat_template" ]]; then
  echo "Froggeric v22.1 chat template not found at $chat_template" >&2
  echo "Download it with the pinned command in README.md, or set CHAT_TEMPLATE." >&2
  exit 1
fi

export VLLM_METAL_USE_PAGED_ATTENTION=1
export VLLM_METAL_MEMORY_FRACTION=auto
export VLLM_METAL_GDN_LAZY_KERNELS=1
export VLLM_METAL_DECODE_PIPELINE=1

echo "Starting $model: $profile context, $sequences sequence(s), batch $batch"
echo "Chat template: $chat_template"

exec "$vllm" serve "$model" \
  --revision "$revision" \
  --served-model-name qwen3.8-27b \
  --host 127.0.0.1 \
  --port 8000 \
  --max-model-len "$context" \
  --max-num-seqs "$sequences" \
  --max-num-batched-tokens "$batch" \
  --gpu-memory-utilization 0.75 \
  --chat-template "$chat_template" \
  --enable-auto-tool-choice \
  --tool-call-parser qwen3_xml \
  --reasoning-parser qwen3
