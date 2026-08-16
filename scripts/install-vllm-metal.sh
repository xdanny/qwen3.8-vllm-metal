#!/usr/bin/env bash

set -euo pipefail

install_url="${VLLM_METAL_INSTALL_URL:-https://raw.githubusercontent.com/vllm-project/vllm-metal/main/install.sh}"
install_file="$(mktemp)"
trap 'rm -f "$install_file"' EXIT

echo "Downloading the official installer from:"
echo "  $install_url"
curl --fail --silent --show-error --location "$install_url" --output "$install_file"

if ! grep -q 'repo_name="vllm-metal"' "$install_file"; then
  echo "Downloaded file does not look like the vLLM Metal installer." >&2
  exit 1
fi

bash "$install_file"
