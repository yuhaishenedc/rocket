#!/bin/bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
runtime="$root/.runtime"
offline="$root/offline"

if [[ "$(uname -sm)" != "Linux x86_64" ]]; then
    printf '%s\n' '此离线包适用于 Ubuntu 22.04 x86_64（amd64）。' >&2
    exit 1
fi

(cd -- "$offline" && sha256sum -c SHA256SUMS)
staging="$(mktemp -d -- "$root/.runtime-install.XXXXXXXX")"
trap 'rm -rf -- "$staging"' EXIT
if [[ ! -d "$root/.drawio" ]]; then
    tar --no-same-owner -xzf "$offline/drawio-linux-amd64.tar.gz" -C "$staging"
    mv -T -- "$staging/drawio-runtime" "$root/.drawio"
fi
if [[ -e "$runtime" || -L "$runtime" ]]; then
    "$runtime/bin/python3.10" -I -m pip --isolated --disable-pip-version-check check
    printf '%s\n' '已安装。可执行 bash md2word.sh --help 查看用法。'
    exit 0
fi

tar -xzf "$offline/python.tar.gz" -C "$staging"
python="$staging/python/bin/python3.10"
export PIP_CONFIG_FILE=/dev/null
"$python" -I -m pip --isolated --disable-pip-version-check --no-cache-dir install \
    --no-index --only-binary=:all: --require-hashes --find-links "$offline/wheels" \
    -r "$offline/requirements.txt"
"$python" -I -m pip --isolated --disable-pip-version-check check
"$python" -I "$root/scripts/md_to_word.py" --help >/dev/null
mv -T -- "$staging/python" "$runtime"
printf '%s\n' '安装完成。可执行 bash md2word.sh --help 查看用法。'
