#!/usr/bin/env bash
# Run only inside the isolated Ubuntu 22.04 builder.
set -euo pipefail
exec > >(tee /bundle/docs/logs/stage-runtime.log) 2>&1
mkdir -p /opt/cpp-dev/{node,nvim,bin,harness} /root/.config/nvim
cd /bundle/payload/downloads
grep 'node-v24.22.3-linux-x64.tar.xz$' SHASUMS256.txt | sha256sum -c -
grep 'lazygit_0.66.3_linux_x86_64.tar.gz$' checksums.txt | sha256sum -c -
tar -xJf node-v24.22.3-linux-x64.tar.xz -C /opt/cpp-dev/node --strip-components=1
tar -xzf nvim-linux-x86_64.tar.gz -C /opt/cpp-dev/nvim --strip-components=1
tar -xzf lazygit_0.66.3_linux_x86_64.tar.gz -C /opt/cpp-dev/bin lazygit
ln -sfn /usr/bin/fdfind /opt/cpp-dev/bin/fd
export PATH=/opt/cpp-dev/bin:/opt/cpp-dev/nvim/bin:/opt/cpp-dev/node/bin:$PATH
cd /opt/cpp-dev/harness
printf '{"private":true,"dependencies":{"@deepseek-ai/dsh":"0.2.2-rc.1"}}\n' > package.json
npm install --no-audit --no-fund
cp package.json package-lock.json /bundle/config/
./node_modules/.bin/dsh --version
./node_modules/.bin/dsh --help > /bundle/docs/upstream/dsh-help.txt
./node_modules/.bin/dsh web --help > /bundle/docs/upstream/dsh-web-help.txt
cp -a /bundle/config/nvim/. /root/.config/nvim/
export DEV_ENV_BUILD=1
if [[ -f /root/.config/nvim/lazy-lock.json ]]; then
  timeout 600 nvim --headless '+Lazy! restore' +qa
else
  timeout 600 nvim --headless '+Lazy! sync' +qa
fi
cp /root/.config/nvim/lazy-lock.json /bundle/config/nvim/
echo RUNTIME_READY
