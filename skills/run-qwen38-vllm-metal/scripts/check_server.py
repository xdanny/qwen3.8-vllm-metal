#!/usr/bin/env python3
"""Check a local vLLM endpoint without third-party Python packages."""

import argparse
import json
from urllib.error import URLError
from urllib.request import urlopen


parser = argparse.ArgumentParser()
parser.add_argument("--base-url", default="http://127.0.0.1:8000")
args = parser.parse_args()
base_url = args.base_url.rstrip("/")

try:
    with urlopen(f"{base_url}/health", timeout=5) as response:
        if response.status != 200:
            raise SystemExit(f"health returned HTTP {response.status}")
    with urlopen(f"{base_url}/v1/models", timeout=5) as response:
        body = json.load(response)
except URLError as exc:
    raise SystemExit(f"server unavailable at {base_url}: {exc}") from exc

models = [item.get("id", "<missing id>") for item in body.get("data", [])]
print(json.dumps({"base_url": base_url, "healthy": True, "models": models}, indent=2))
