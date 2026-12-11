#!/usr/bin/env bash
set -euo pipefail
export PATH=/opt/cpp-dev/bin:/opt/cpp-dev/nvim/bin:/opt/cpp-dev/node/bin:$PATH
exec > >(tee /bundle/docs/logs/finish-runtime.log) 2>&1
python3 - <<'PY'
import urllib.request,json,pathlib,gzip
url='https://api.github.com/repos/tree-sitter/tree-sitter/releases/latest'
data=json.load(urllib.request.urlopen(url))
pathlib.Path('/bundle/docs/upstream/tree-sitter-release.json').write_text(json.dumps(data,indent=2))
asset=next(a for a in data['assets'] if a['name']=='tree-sitter-linux-x64.gz')
body=urllib.request.urlopen(asset['browser_download_url']).read()
pathlib.Path('/bundle/payload/downloads/tree-sitter-linux-x64.gz').write_bytes(body)
pathlib.Path('/opt/cpp-dev/bin/tree-sitter').write_bytes(gzip.decompress(body))
print('tree-sitter',data['tag_name'],asset['browser_download_url'])
PY
chmod +x /opt/cpp-dev/bin/tree-sitter
cp -a /bundle/config/nvim/. /root/.config/nvim/
DEV_ENV_BUILD=1 timeout 240 nvim --headless '+lua require("nvim-treesitter").install({"c","cpp","lua","vim","vimdoc","query","bash","json","markdown","markdown_inline"}):wait(180000)' +qa
cp /root/.config/nvim/lazy-lock.json /bundle/config/nvim/
cd /opt/cpp-dev/harness
npm install-scripts ls
node -e 'require("koffi"); require("node-pty"); console.log("Native modules load OK")'
echo FINISH_READY
