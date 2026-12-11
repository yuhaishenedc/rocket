#!/usr/bin/env bash
set -euo pipefail
source "${DEV_ENV_PREFIX:-$HOME/.local/share/cpp-dev}/env.sh"
[[ $EUID != 0 ]] || { echo 'Do not run Harness as root'; exit 1; }
umask 077
export DSH_HOME=${DSH_HOME:-$HOME/.local/share/cpp-dev-harness}
export DSH_PERMISSION_MODE=${DSH_PERMISSION_MODE:-read-only}
case "$DSH_PERMISSION_MODE" in read-only|workspace-write) ;; *) echo 'Only read-only or workspace-write is allowed by this launcher'; exit 2 ;; esac
mkdir -p "$DSH_HOME"; chmod 700 "$DSH_HOME"
cd -- "${1:-.}"
bind_host=${DSH_HOST:-$(hostname -I | awk '{print $1}')}
[[ -n "$bind_host" ]] || { echo 'No interface IP found. Set DSH_HOST to the VM network IP.'; exit 2; }
exec "$DEV_ENV_PREFIX/runtime/harness/node_modules/.bin/dsh" web --no-open --host "$bind_host" --port "${DSH_PORT:-8080}"
