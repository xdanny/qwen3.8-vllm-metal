SHELL := /bin/bash

.PHONY: install doctor serve smoke benchmark verify skill-check

install:
	./scripts/install-vllm-metal.sh

doctor:
	./scripts/doctor.sh

serve:
	./scripts/serve.sh balanced

smoke:
	./scripts/smoke-api.sh

benchmark:
	./scripts/benchmark.py

skill-check:
	python3 scripts/validate-skill.py skills/run-qwen38-vllm-metal

verify:
	./scripts/verify.sh
