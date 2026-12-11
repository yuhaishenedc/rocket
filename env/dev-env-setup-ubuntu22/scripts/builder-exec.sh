#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
BUILD=/var/tmp/cpp-offline-jammy-20261114/root
[[ $EUID == 0 && -f "$BUILD/etc/os-release" ]] || exit 1
mountpoint -q "$BUILD/bundle" || mount --bind "$ROOT" "$BUILD/bundle"
for p in dev proc sys; do
  mountpoint -q "$BUILD/$p" || mount --rbind "/$p" "$BUILD/$p"
  mount --make-rslave "$BUILD/$p"
done
exec chroot "$BUILD" "$@"
