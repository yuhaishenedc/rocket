# Ubuntu 22.04 verification

2026-11-14: PASS. Fresh Ubuntu Base 22.04.5 amd64, network disabled with unshare --net. Local APT dependency installation, ordinary-user deployment, repeated installation, C++ build/tests, clangd, Neovim integration, GDB DAP and tmux tests passed.

See logs/offline-verification/results.txt and environment-report.md for actual versions. Interactive SSH/UI and cloud model calls require target-machine verification. GDB 15.2 was compiled on Jammy.
