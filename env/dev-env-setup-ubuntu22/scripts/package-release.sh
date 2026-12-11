#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT/.."
name=ubuntu22.04-cpp-dev-offline-20261114.tar.gz
tar --exclude='dev-env-setup/vendor' --exclude='dev-env-setup/docs/logs/offline-verification/cpp-demo' -czf "$name.partial" dev-env-setup
mv -- "$name.partial" "$name"
sha256sum "$name" > "$name.sha256"
tar -tzf "$name" >/dev/null
ls -lh "$name" "$name.sha256"
