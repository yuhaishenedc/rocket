#!/usr/bin/env bash
set -euo pipefail
source "${DEV_ENV_PREFIX:-$HOME/.local/share/cpp-dev}/env.sh"
PROJECT=$(realpath -- "${1:-.}")
SESSION=${2:-cpp-dev}
[[ -d "$PROJECT" && $SESSION =~ ^[a-zA-Z0-9_-]+$ ]] || exit 2
# A dedicated tmux server leaves existing sessions and user configuration alone.
T=(tmux -L "${DEV_ENV_TMUX_SOCKET:-cpp-dev}" -f "$DEV_ENV_PREFIX/tmux/tmux.conf")
if ! "${T[@]}" has-session -t "=$SESSION" 2>/dev/null; then
  "${T[@]}" new-session -d -s "$SESSION" -n edit -c "$PROJECT"
  "${T[@]}" send-keys -t "$SESSION:edit" 'nvim' Enter
  "${T[@]}" new-window -t "$SESSION:" -n build -c "$PROJECT"
  "${T[@]}" new-window -t "$SESSION:" -n git -c "$PROJECT"
  "${T[@]}" send-keys -t "$SESSION:git" 'lazygit' Enter
  "${T[@]}" new-window -t "$SESSION:" -n agent -c "$PROJECT"
  "${T[@]}" select-window -t "$SESSION:edit"
fi
[[ ${DEV_ENV_NO_ATTACH:-0} != 1 ]] || exit 0
exec "${T[@]}" attach-session -t "=$SESSION"
