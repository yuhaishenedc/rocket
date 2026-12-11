#!/usr/bin/env bash
set -euo pipefail
export PATH=/opt/cpp-dev/bin:/opt/cpp-dev/nvim/bin:/opt/cpp-dev/node/bin:$PATH
cp -a /bundle/config/nvim/. /root/.config/nvim/
timeout 60 nvim --headless /tmp/cpp-acceptance/src/main.cpp '+luafile /bundle/scripts/test-nvim.lua' > /bundle/docs/logs/nvim-integration.log 2>&1
shellcheck -S warning /bundle/install.sh /bundle/verify.sh /bundle/scripts/*.sh > /bundle/docs/logs/shellcheck.log
fixture=$(mktemp -d /tmp/worktree-acceptance.XXXXXX)
cp -a /bundle/examples/cpp-demo/. "$fixture/"
chown -R root:root "$fixture"
git -C "$fixture" init -b main
git -C "$fixture" -c user.name=Acceptance -c user.email=acceptance@localhost add .
git -C "$fixture" -c user.name=Acceptance -c user.email=acceptance@localhost commit -m 'isolated acceptance fixture'
run="verify-$(date +%s)"
python3 /bundle/scripts/worktree-task.py prepare "$fixture" --run "$run" > /bundle/docs/logs/worktree.log 2>&1
python3 /bundle/scripts/worktree-task.py gate "$fixture" --run "$run" >> /bundle/docs/logs/worktree.log 2>&1
cp "$fixture-agent-runs/$run/implementer-gate.json" /bundle/docs/logs/worktree-gate.json
tar -czf /bundle/payload/runtime.tar.gz -C /opt/cpp-dev .
tar --exclude='*/.git' -czf /bundle/payload/nvim-data.tar.gz -C /root/.local/share/nvim .
cd /bundle/payload
find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS
echo PAYLOAD_READY
