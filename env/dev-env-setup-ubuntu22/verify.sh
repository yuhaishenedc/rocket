#!/usr/bin/env bash
set -uo pipefail
ROOT=$(cd -- "$(dirname -- "$0")" && pwd)
[[ ! -f ${DEV_ENV_PREFIX:-$HOME/.local/share/cpp-dev}/env.sh ]] || source "${DEV_ENV_PREFIX:-$HOME/.local/share/cpp-dev}/env.sh"
REPORT=${VERIFY_OUTPUT:-$HOME/cpp-dev-verification-$(date +%Y%m%d-%H%M%S)}
mkdir -p "$REPORT"
bash "$ROOT/scripts/probe.sh" "$REPORT/environment-report.md"
failed=0
check() {
  local name=$1; shift
  if "$@" > "$REPORT/$name.log" 2>&1; then echo "PASS $name" | tee -a "$REPORT/results.txt";
  else echo "FAIL $name (see $REPORT/$name.log)" | tee -a "$REPORT/results.txt"; failed=1; fi
}
check nvim nvim --headless '+lua assert(vim.fn.has("nvim-0.11.2") == 1); assert(vim.fn.filereadable(vim.fn.stdpath("config") .. "/lazy-lock.json") == 1)' +qa
# Build a private copy: verification never writes into the user's project.
cp -a "$ROOT/examples/cpp-demo" "$REPORT/cpp-demo"
check git-init git -C "$REPORT/cpp-demo" init -b main
check git-add git -C "$REPORT/cpp-demo" add .
check git-commit git -C "$REPORT/cpp-demo" -c user.name=Acceptance -c user.email=acceptance@localhost commit -m 'acceptance fixture'
check configure cmake -S "$REPORT/cpp-demo" -B "$REPORT/cpp-demo/build" -G Ninja -DCMAKE_BUILD_TYPE=Debug
check build cmake --build "$REPORT/cpp-demo/build"
check ctest ctest --test-dir "$REPORT/cpp-demo/build" --output-on-failure
check clangd clangd --check="$REPORT/cpp-demo/src/main.cpp" --compile-commands-dir="$REPORT/cpp-demo/build"
check nvim-integration timeout 75 nvim --headless "$REPORT/cpp-demo/src/main.cpp" "+luafile $ROOT/scripts/test-nvim.lua"
check search rg 'checked_add' "$REPORT/cpp-demo"
check dap timeout 120 python3 "$ROOT/scripts/test-dap.py" "$REPORT/cpp-demo/build/cpp-demo"
check lazygit lazygit --version
socket="cpp-verify-$$"
check tmux-create tmux -L "$socket" new-session -d -s verify
check tmux-split tmux -L "$socket" split-window -h -t verify
check tmux-windows tmux -L "$socket" new-window -t verify
tmux -L "$socket" kill-server 2>/dev/null || true
check session-layout env DEV_ENV_TMUX_SOCKET="$socket" DEV_ENV_NO_ATTACH=1 bash "$ROOT/scripts/start-dev-session.sh" "$REPORT/cpp-demo" layout
tmux -L "$socket" list-windows -t layout > "$REPORT/session-windows.log" 2>&1
tmux -L "$socket" kill-server 2>/dev/null || true
printf '%s\n' 'MANUAL: interactive completion/jumps/diagnostics, gitsigns, Lazygit staging/commit/conflicts, debugger attach, terminal keys, SSH reconnect, Harness model calls/parallel agents/worktree agent edits.' | tee -a "$REPORT/results.txt"
echo "Report: $REPORT"
exit "$failed"
