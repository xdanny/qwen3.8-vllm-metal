#!/usr/bin/env python3
"""Run a small reproducible latency/throughput probe against Chat Completions."""

import argparse
from concurrent.futures import ThreadPoolExecutor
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
parser.add_argument("--concurrency", type=int, default=1)
parser.add_argument("--max-tokens", type=int, default=128)
parser.add_argument("--prompt-repeat", type=int, default=1)
parser.add_argument("--label", default="unlabelled")
parser.add_argument(
    "--prompt",
    default="Write a Python function that returns the first n Fibonacci numbers, then explain its complexity briefly.",
)
args = parser.parse_args()

if args.runs < 1 or args.warmups < 0 or args.concurrency < 1 or args.prompt_repeat < 1:
    raise SystemExit("runs, concurrency, and prompt-repeat must be positive; warmups cannot be negative")

url = args.base_url.rstrip("/") + "/v1/chat/completions"
payload = {
    "model": args.model,
    "messages": [{"role": "user", "content": "\n".join([args.prompt] * args.prompt_repeat)}],
    "temperature": 0,
    "top_p": 1,
    "seed": 0,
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

batch_started = time.perf_counter()
with ThreadPoolExecutor(max_workers=args.concurrency) as executor:
    results = list(executor.map(lambda _: request_once(), range(args.runs)))
batch_elapsed = time.perf_counter() - batch_started
rates = [item["output_tokens_per_second"] for item in results if item["output_tokens_per_second"] is not None]
total_output_tokens = sum(item["output_tokens"] for item in results)
report = {
    "timestamp": datetime.now(timezone.utc).isoformat(),
    "machine": platform.machine(),
    "base_url": args.base_url,
    "model": args.model,
    "label": args.label,
    "warmups": args.warmups,
    "concurrency": args.concurrency,
    "prompt_repeat": args.prompt_repeat,
    "runs": results,
    "batch_elapsed_seconds": round(batch_elapsed, 3),
    "aggregate_output_tokens_per_second": round(total_output_tokens / batch_elapsed, 3),
    "median_elapsed_seconds": round(statistics.median(item["elapsed_seconds"] for item in results), 3),
    "median_output_tokens_per_second": round(statistics.median(rates), 3) if rates else None,
    "note": "End-to-end non-streaming measurement; aggregate throughput uses total output tokens divided by batch wall time and does not measure time to first token.",
}
print(json.dumps(report, indent=2))
