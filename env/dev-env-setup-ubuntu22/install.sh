#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")" && pwd)
SYSTEM=0; REPLACE=0
for arg in "$@"; do
  case "$arg" in
    --system) SYSTEM=1 ;;
    --replace-with-backup) REPLACE=1 ;;
    *) echo 'Usage: bash install.sh [--system] [--replace-with-backup]'; exit 2 ;;
  esac
done
source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 22.04 && $(uname -m) == x86_64 ]] || { echo 'Requires Ubuntu 22.04 x86_64'; exit 1; }
[[ $EUID != 0 ]] || { echo 'Run as the target normal user; --system uses sudo only for APT.'; exit 1; }
PREFIX=${DEV_ENV_PREFIX:-$HOME/.local/share/cpp-dev}
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}/cpp-dev-nvim
DATA=${XDG_DATA_HOME:-$HOME/.local/share}/cpp-dev-nvim
mkdir -p "$PREFIX/reports"
bash "$ROOT/scripts/probe.sh" "$PREFIX/reports/environment-before-$(date +%Y%m%d-%H%M%S).md"
[[ -f "$ROOT/payload/SHA256SUMS" ]] || { echo 'Missing payload manifest; this is not a complete offline bundle.'; exit 1; }
(cd "$ROOT/payload" && sha256sum -c SHA256SUMS)
bundle_id=$(sha256sum "$ROOT/payload/SHA256SUMS" | cut -d' ' -f1)
if [[ -f "$PREFIX/installed-bundle" && $(cat "$PREFIX/installed-bundle") == "$bundle_id" ]]; then
  echo "This bundle is already installed. source \"$PREFIX/env.sh\""; exit 0
fi
for path in "$CONFIG" "$DATA" "$PREFIX/runtime"; do
  if [[ -e $path && $REPLACE != 1 ]]; then
    echo "Existing path retained: $path. Review it, then explicitly use --replace-with-backup."; exit 1
  fi
done
if [[ $SYSTEM == 1 ]]; then
  # Local package arguments and --no-download prohibit network fallback.
  sudo cp -- "$ROOT"/payload/debs/*.deb /var/cache/apt/archives/
  sudo apt-get --no-download install "$ROOT"/payload/debs/*.deb
fi
for tool in git g++ cmake ninja rg fdfind tmux gdb clangd python3; do
  command -v "$tool" >/dev/null || { echo "Missing $tool. Rerun with --system."; exit 1; }
done
backup="$PREFIX/backups/$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$backup" "$PREFIX/runtime" "$(dirname "$CONFIG")" "$(dirname "$DATA")"
for path in "$CONFIG" "$DATA" "$PREFIX/runtime"; do
  if [[ -e $path && -n $(ls -A "$path") ]]; then
    target="$backup/$(basename "$path")"; [[ $path != "$DATA" ]] || target="$backup/nvim-data"
    mv -- "$path" "$target"; printf '%s\t%s\n' "$target" "$path" >> "$backup/restore.tsv"
  fi
done
mkdir -p "$PREFIX/runtime" "$CONFIG" "$DATA"
tar -xzf "$ROOT/payload/runtime.tar.gz" -C "$PREFIX/runtime"
tar -xzf "$ROOT/payload/nvim-data.tar.gz" -C "$DATA"
cp -a "$ROOT/config/nvim/." "$CONFIG/"
cp -a "$ROOT/config/tmux" "$PREFIX/"
cp -a "$ROOT/scripts" "$PREFIX/"
mkdir -p "$PREFIX/bin"
printf 'export DEV_ENV_PREFIX=%q\nexport NVIM_APPNAME=cpp-dev-nvim\nexport PATH=%q/runtime/bin:%q/runtime/nvim/bin:%q/runtime/node/bin:%q/bin:$PATH\n' "$PREFIX" "$PREFIX" "$PREFIX" "$PREFIX" "$PREFIX" > "$PREFIX/env.sh"
printf '%s\n' "$bundle_id" > "$PREFIX/installed-bundle"
echo "Installed. Activate: source \"$PREFIX/env.sh\""
echo "Original ~/.config/nvim, ~/.tmux.conf, shell files and Git config were not changed."
echo "Backup manifest (if replacements were approved): $backup/restore.tsv"
