#!/bin/bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
python="$root/.runtime/bin/python3.10"
if [[ ! -x "$python" ]]; then
    printf '请先执行 bash "%s/install-offline.sh"。\n' "$root" >&2
    exit 1
fi
exec "$python" -I "$root/scripts/md_to_word.py" "$@"
