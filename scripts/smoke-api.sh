#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "$0")/lib.sh"

require_command curl
require_command python3
require_server

base="$(server_url)"
model="$(served_model)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

echo "Checking advertised model identity..."
curl --silent --show-error --fail "$base/v1/models" >"$tmp_dir/models.json"
python3 - "$tmp_dir/models.json" "$model" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    payload = json.load(handle)
model = sys.argv[2]
ids = [item["id"] for item in payload.get("data", [])]
if model not in ids:
    raise SystemExit(f"expected served model {model!r}; server advertised {ids!r}")
print(f"PASS  model identity: {model}")
PY

echo "Checking Chat Completions..."
curl --silent --show-error --fail \
  --header 'Content-Type: application/json' \
  --data "{\"model\":\"$model\",\"messages\":[{\"role\":\"user\",\"content\":\"Reply with exactly CHAT_OK\"}],\"temperature\":0,\"max_tokens\":64}" \
  "$base/v1/chat/completions" >"$tmp_dir/chat.json"
python3 - "$tmp_dir/chat.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    payload = json.load(handle)
message = payload["choices"][0]["message"]
text = "\n".join(filter(None, [message.get("reasoning_content"), message.get("content")]))
if "CHAT_OK" not in text:
    raise SystemExit(f"unexpected chat response: {text!r}")
print("PASS  Chat Completions")
PY

echo "Checking parsed tool calls..."
curl --silent --show-error --fail \
  --header 'Content-Type: application/json' \
  --data "{\"model\":\"$model\",\"messages\":[{\"role\":\"user\",\"content\":\"Use the weather tool for Helsinki. Do not answer from memory.\"}],\"tools\":[{\"type\":\"function\",\"function\":{\"name\":\"get_weather\",\"description\":\"Get current weather for a city\",\"parameters\":{\"type\":\"object\",\"properties\":{\"city\":{\"type\":\"string\"}},\"required\":[\"city\"]}}}],\"tool_choice\":\"required\",\"temperature\":0,\"max_tokens\":128}" \
  "$base/v1/chat/completions" >"$tmp_dir/tools.json"
python3 - "$tmp_dir/tools.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    payload = json.load(handle)
calls = payload["choices"][0]["message"].get("tool_calls") or []
if not calls:
    raise SystemExit(f"model emitted no parsed tool call: {payload!r}")
call = calls[0].get("function", {})
arguments = json.loads(call.get("arguments", "{}"))
if call.get("name") != "get_weather" or arguments.get("city") != "Helsinki":
    raise SystemExit(f"unexpected tool call: {calls!r}")
print("PASS  parsed tool call")
PY

echo "Checking Responses API..."
curl --silent --show-error --fail \
  --header 'Content-Type: application/json' \
  --data "{\"model\":\"$model\",\"input\":\"Reply with exactly RESPONSES_OK\",\"temperature\":0,\"max_output_tokens\":64}" \
  "$base/v1/responses" >"$tmp_dir/responses.json"
python3 - "$tmp_dir/responses.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    payload = json.load(handle)
texts = []
for item in payload.get("output", []):
    if item.get("type") == "reasoning":
        for part in item.get("summary", []):
            texts.append(part.get("text", ""))
    for part in item.get("content", []):
        if part.get("type") in {"output_text", "text"}:
            texts.append(part.get("text", ""))
text = "\n".join(texts)
if "RESPONSES_OK" not in text:
    raise SystemExit(f"unexpected Responses output: {text!r}")
print("PASS  Responses API")
PY

echo "Checking Anthropic Messages API..."
curl --silent --show-error --fail \
  --header 'Content-Type: application/json' \
  --header 'x-api-key: dummy' \
  --header 'anthropic-version: 2023-06-01' \
  --data "{\"model\":\"$model\",\"messages\":[{\"role\":\"user\",\"content\":\"Reply with exactly ANTHROPIC_OK\"}],\"temperature\":0,\"max_tokens\":64}" \
  "$base/v1/messages" >"$tmp_dir/messages.json"
python3 - "$tmp_dir/messages.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    payload = json.load(handle)
text = "\n".join(part.get("text", "") for part in payload.get("content", []) if part.get("type") in {"text", "thinking"})
if "ANTHROPIC_OK" not in text:
    raise SystemExit(f"unexpected Anthropic output: {text!r}")
print("PASS  Anthropic Messages API")
PY

echo "All API smoke checks passed. Raw responses were temporary and have been removed."
