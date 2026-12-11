#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
mkdir -p "$ROOT/vendor/harness" "$ROOT/config/nvim"
tar -xzf "$ROOT/payload/downloads/deepseek-ai__deepseek-harness.tar.gz" -C "$ROOT/vendor/harness" --strip-components=1
tar -xzf "$ROOT/payload/downloads/LazyVim__starter.tar.gz" -C "$ROOT/config/nvim" --strip-components=1
