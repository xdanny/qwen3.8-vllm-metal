#!/usr/bin/env bash

set -euo pipefail

profile="${1:-balanced}"
served_name="${SERVED_MODEL_NAME:-qwen3.8-27b}"
host="${VLLM_HOST:-127.0.0.1}"
port="${VLLM_PORT:-8000}"
vllm_bin="${VLLM_BIN:-$HOME/.venv-vllm-metal/bin/vllm}"

case "$profile" in
  smoke)
    default_model=mlx-community/Qwen3.8-27B-4bit
    default_revision=3e6447f082e89cc7f0bc6e5441afd38dfce760ff
    default_context=8192
    default_sequences=2
    default_batch_tokens=4096
    default_memory=0.75
    ;;
  balanced)
    default_model=mlx-community/Qwen3.8-27B-4bit
    default_revision=3e6447f082e89cc7f0bc6e5441afd38dfce760ff
    default_context=65536
    default_sequences=4
    default_batch_tokens=8192
    default_memory=0.85
    ;;
  long)
    default_model=mlx-community/Qwen3.8-27B-4bit
    default_revision=3e6447f082e89cc7f0bc6e5441afd38dfce760ff
    default_context=131072
    default_sequences=2
    default_batch_tokens=4096
    default_memory=0.90
    ;;
  throughput)
    default_model=mlx-community/Qwen3.8-27B-4bit
    default_revision=3e6447f082e89cc7f0bc6e5441afd38dfce760ff
    default_context=32768
    default_sequences=8
    default_batch_tokens=16384
    default_memory=0.90
    ;;
  quality)
    default_model=mlx-community/Qwen3.8-27B-8bit
    default_revision=
    default_context=16384
    default_sequences=2
    default_batch_tokens=4096
    default_memory=0.82
    ;;
  *)
    echo "Unknown profile: $profile (expected smoke, balanced, long, throughput, or quality)" >&2
    exit 2
    ;;
esac

model_id="${MODEL_ID:-$default_model}"
model_revision="${MODEL_REVISION:-$default_revision}"
max_model_len="${MAX_MODEL_LEN:-$default_context}"
max_num_seqs="${MAX_NUM_SEQS:-$default_sequences}"
max_num_batched_tokens="${MAX_NUM_BATCHED_TOKENS:-$default_batch_tokens}"
gpu_memory_utilization="${GPU_MEMORY_UTILIZATION:-$default_memory}"
tool_parser="${TOOL_CALL_PARSER:-qwen3_xml}"
reasoning_parser="${REASONING_PARSER:-qwen3}"

if [[ ! -x "$vllm_bin" ]]; then
  echo "vLLM not found at $vllm_bin. Run ./scripts/install-vllm-metal.sh first." >&2
  exit 1
fi

echo "Profile:              $profile"
echo "Checkpoint:           $model_id"
echo "Revision:             ${model_revision:-latest}"
echo "Served model:         $served_name"
echo "Endpoint:             http://$host:$port"
echo "Maximum context:      $max_model_len"
echo "Concurrent sequences: $max_num_seqs"
echo "Batched tokens:       $max_num_batched_tokens"
echo "Memory utilization:   $gpu_memory_utilization"
echo "Tool parser:          $tool_parser"
echo "Reasoning parser:     $reasoning_parser"

export VLLM_METAL_USE_PAGED_ATTENTION="${VLLM_METAL_USE_PAGED_ATTENTION:-1}"
export VLLM_METAL_MEMORY_FRACTION="${VLLM_METAL_MEMORY_FRACTION:-auto}"
export VLLM_METAL_GDN_LAZY_KERNELS="${VLLM_METAL_GDN_LAZY_KERNELS:-1}"
export VLLM_METAL_DECODE_PIPELINE="${VLLM_METAL_DECODE_PIPELINE:-1}"

args=(serve "$model_id")
if [[ -n "$model_revision" ]]; then
  args+=(--revision "$model_revision")
fi
args+=(
  --served-model-name "$served_name" \
  --host "$host" \
  --port "$port" \
  --max-model-len "$max_model_len" \
  --max-num-seqs "$max_num_seqs" \
  --max-num-batched-tokens "$max_num_batched_tokens" \
  --gpu-memory-utilization "$gpu_memory_utilization" \
  --enable-auto-tool-choice \
  --tool-call-parser "$tool_parser" \
  --reasoning-parser "$reasoning_parser"
)

exec "$vllm_bin" "${args[@]}"
