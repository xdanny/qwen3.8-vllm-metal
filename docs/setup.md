# Installation and first launch

## 1. Confirm the host

Run `./scripts/doctor.sh`. vLLM Metal requires macOS, Apple Silicon, and native arm64 Python 3.12. On a 64 GB Mac, start with the 4-bit checkpoint and the `smoke` profile rather than maximizing context immediately.

## 2. Install vLLM Metal

The wrapper downloads the official installer to a temporary file, performs a small identity check, and executes it:

```bash
./scripts/install-vllm-metal.sh
```

The upstream installer creates `~/.venv-vllm-metal`. On the locally tested 2026-08-16 install it selected vLLM 0.27.1, MLX 0.32.0, and a vLLM Metal 0.3.0 development wheel. Always record the versions actually installed.

For an immutable run, override the installer URL with a reviewed commit:

```bash
VLLM_METAL_INSTALL_URL=https://raw.githubusercontent.com/vllm-project/vllm-metal/<commit>/install.sh \
./scripts/install-vllm-metal.sh
```

## 3. Start small

```bash
./scripts/serve.sh smoke
```

The first start downloads `mlx-community/Qwen3.8-27B-4bit`. Its model revision at tutorial creation was `3e6447f082e89cc7f0bc6e5441afd38dfce760ff`; pin that revision when publishing benchmark numbers.

To download before starting the server, use the Hugging Face client installed in the vLLM Metal environment:

```bash
~/.venv-vllm-metal/bin/hf download \
  mlx-community/Qwen3.8-27B-4bit \
  --revision 3e6447f082e89cc7f0bc6e5441afd38dfce760ff
```

Do not add `--local-dir` inside this repository. With no local directory, Hugging Face stores the files in its normal user cache (normally `~/.cache/huggingface/hub`), outside Git. The command prints the resolved snapshot path when complete.

If the Xet-backed transfer stalls, use the documented HTTP fallback in [troubleshooting](troubleshooting.md#first-model-download-stops-changing).

Wait for the server to listen on `127.0.0.1:8000`. From a second terminal run `./scripts/smoke-api.sh`. It verifies the advertised model ID, a parsed function call, and three protocol surfaces:

1. OpenAI Chat Completions
2. OpenAI Responses
3. Anthropic Messages

Only after all three pass should you test the harnesses.

## 4. Move to balanced

Stop the smoke server with Ctrl-C, then run `./scripts/serve.sh balanced`. The balanced profile exposes 64K context, admits four sequences, caps batched tokens at 8192, and uses 0.75 memory utilization. Those values were selected from the local measurements in the results document; they remain workload- and machine-specific.

## 5. Keep the endpoint local

The default host is `127.0.0.1`. Changing it to `0.0.0.0` exposes an unauthenticated model endpoint unless you add an authentication boundary. This tutorial does not make that change.
