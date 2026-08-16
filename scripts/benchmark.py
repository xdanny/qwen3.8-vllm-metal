#!/usr/bin/env python3
"""Run a small reproducible latency/throughput probe against Chat Completions."""

import argparse
from datetime import datetime, timezone
import json
import platform
import statistics
import time
from urllib.request import Request, urlopen


parser = argparse.ArgumentParser()
parser.add_argument("--base-url", default="http://127.0.0.1:8000")
parser.add_argument("--model", default="qwen3.8-27b")
parser.add_argument("--runs", type=int, default=3)
parser.add_argument("--warmups", type=int, default=1)
parser.add_argument("--max-tokens", type=int, default=128)
parser.add_argument(
    "--prompt",
    default="Write a Python function that returns the first n Fibonacci numbers, then explain its complexity briefly.",
)
args = parser.parse_args()

if args.runs < 1 or args.warmups < 0:
    raise SystemExit("runs must be positive and warmups cannot be negative")

url = args.base_url.rstrip("/") + "/v1/chat/completions"
payload = {
    "model": args.model,
    "messages": [{"role": "user", "content": args.prompt}],
    "temperature": 0,
    "max_tokens": args.max_tokens,
}


def request_once() -> dict:
    request = Request(
        url,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
    )
    started = time.perf_counter()
    with urlopen(request, timeout=900) as response:
        body = json.load(response)
    elapsed = time.perf_counter() - started
    usage = body.get("usage", {})
    output_tokens = usage.get("completion_tokens") or 0
    return {
        "elapsed_seconds": round(elapsed, 3),
        "prompt_tokens": usage.get("prompt_tokens"),
        "output_tokens": output_tokens,
        "output_tokens_per_second": round(output_tokens / elapsed, 3) if output_tokens else None,
        "finish_reason": body.get("choices", [{}])[0].get("finish_reason"),
    }


for _ in range(args.warmups):
    request_once()

results = [request_once() for _ in range(args.runs)]
rates = [item["output_tokens_per_second"] for item in results if item["output_tokens_per_second"] is not None]
report = {
    "timestamp": datetime.now(timezone.utc).isoformat(),
    "machine": platform.machine(),
    "base_url": args.base_url,
    "model": args.model,
    "warmups": args.warmups,
    "runs": results,
    "median_elapsed_seconds": round(statistics.median(item["elapsed_seconds"] for item in results), 3),
    "median_output_tokens_per_second": round(statistics.median(rates), 3) if rates else None,
    "note": "End-to-end non-streaming measurement; this does not measure time to first token.",
}
print(json.dumps(report, indent=2))
