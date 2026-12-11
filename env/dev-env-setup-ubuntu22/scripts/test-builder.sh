#!/usr/bin/env bash
set -euo pipefail
export PATH=/opt/cpp-dev/bin:/opt/cpp-dev/nvim/bin:/opt/cpp-dev/node/bin:$PATH
exec > >(tee /bundle/docs/logs/linux-acceptance.log) 2>&1
mkdir -p /tmp/cpp-acceptance
cp -a /bundle/examples/cpp-demo/. /tmp/cpp-acceptance/
cmake -S /tmp/cpp-acceptance -B /tmp/cpp-acceptance/build -G Ninja -DCMAKE_BUILD_TYPE=Debug
cmake --build /tmp/cpp-acceptance/build
ctest --test-dir /tmp/cpp-acceptance/build --output-on-failure
clangd --check=/tmp/cpp-acceptance/src/main.cpp --compile-commands-dir=/tmp/cpp-acceptance/build
timeout 120 python3 /bundle/scripts/test-dap.py /tmp/cpp-acceptance/build/cpp-demo
