#!/usr/bin/env bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update
packages=(ca-certificates curl git build-essential cmake ninja-build make ripgrep fd-find tmux gdb clang clangd clang-format python3 python3-venv unzip xz-utils zip locales openssh-client shellcheck)
# An empty dpkg status forces the complete dependency closure into the cache,
# including libraries already present in the builder's Ubuntu Base image.
touch /tmp/empty-dpkg-status
apt-get -y --download-only -o Dir::State::status=/tmp/empty-dpkg-status install "${packages[@]}"
cp /var/cache/apt/archives/*.deb /bundle/payload/debs/
apt-get -y --download-only install "${packages[@]}"
cp /var/cache/apt/archives/*.deb /bundle/payload/debs/
apt-get -y --no-download install "${packages[@]}"
dpkg-query -W -f='${Package}\t${Version}\t${Architecture}\n' > /bundle/docs/apt-installed.tsv
echo 'APT_READY'
