#!/usr/bin/env bash
set -euo pipefail
export PATH=/opt/cpp-dev/node/bin:/opt/cpp-dev/nvim/bin:/opt/cpp-dev/bin:/usr/bin:/bin
# Reviewed upstream postinstall: restores execute bits on bundled PTY helpers only.
node /opt/cpp-dev/harness/node_modules/@deepseek-ai/dsh-subprocess-local/scripts/ensure-spawn-helper.mjs
node /bundle/scripts/test-native.cjs > /bundle/docs/logs/native-pty.log 2>&1
tar -czf /bundle/payload/runtime.tar.gz -C /opt/cpp-dev .
cd /bundle/payload
find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS
