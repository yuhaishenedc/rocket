#!/usr/bin/env bash
set -u
OUT=${1:-environment-report.md}
mkdir -p "$(dirname -- "$OUT")"
{
  printf '# Environment report\n\nGenerated: '; date -Is
  printf '\n```text\n'
  cat /etc/os-release; uname -m; uname -r
  printf 'Shell=%s SSH=%s UID=%s\n' "${SHELL:-unknown}" "${SSH_CONNECTION:+yes}" "$(id -u)"
  if sudo -n true 2>/dev/null; then echo 'Passwordless sudo=yes'; else echo 'Passwordless sudo=no (interactive sudo may work)'; fi
  for tool in nvim vim tmux git gdb g++ clangd cmake ninja node npm lazygit; do
    if command -v "$tool" >/dev/null; then
      if [[ $tool == tmux ]]; then tmux -V; else "$tool" --version 2>&1 | head -n 2; fi
    else printf '%s: MISSING\n' "$tool"; fi
  done
  for p in "$HOME/.config/nvim" "$HOME/.local/share/nvim" "$HOME/.local/state/nvim" "$HOME/.cache/nvim" "$HOME/.tmux.conf" "$HOME/.bashrc" "$HOME/.zshrc"; do
    [[ ! -e $p ]] || stat -c '%A %U %n' "$p"
  done
  for key in HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy all_proxy; do
    [[ -z ${!key:-} ]] || printf '%s is set (value redacted)\n' "$key"
  done
  printf 'Workspace=%s\n' "$PWD"
  printf '```\n\nNetwork: not probed by default (offline safe). Set PROBE_NETWORK=1 to test.\n'
  if [[ ${PROBE_NETWORK:-0} == 1 ]]; then
    for url in https://github.com https://registry.npmjs.org; do
      curl -IsS --max-time 15 "$url" | head -n 1 || true
    done
  fi
} > "$OUT"
echo "$OUT"
