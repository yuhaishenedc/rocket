#!/usr/bin/env bash
set -euo pipefail
export TEST_HOST
TEST_HOST=$(hostname -I | awk '{print $1}')
export TEST_PORT=8080
python3 /bundle/scripts/test-web.py > /bundle/docs/logs/harness-direct-test.txt 2>&1
shellcheck -S warning /bundle/scripts/start-harness.sh
