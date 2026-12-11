#!/usr/bin/env bash
# Host-side builder test. Private root; network namespace has no interfaces.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
TEST=$(mktemp -d /var/tmp/cpp-offline-test.XXXXXX)
echo "$TEST" > "$ROOT/docs/logs/offline-test-root.txt"
tar -xpf /var/tmp/cpp-offline-jammy-20261114/base.tar.gz -C "$TEST"
chmod 755 "$TEST"
mkdir -p "$TEST/bundle"
mount --bind "$ROOT" "$TEST/bundle"
for p in dev proc sys; do mount --rbind "/$p" "$TEST/$p"; mount --make-rslave "$TEST/$p"; done
printf '#!/bin/sh\nexit 101\n' > "$TEST/usr/sbin/policy-rc.d"; chmod +x "$TEST/usr/sbin/policy-rc.d"
cleanup() {
  for p in sys proc dev bundle; do umount -R "$TEST/$p" || true; done
}
trap cleanup EXIT
unshare --net chroot "$TEST" bash /bundle/scripts/test-offline-inner.sh > "$ROOT/docs/logs/offline-install.log" 2>&1
echo 'OFFLINE_INSTALL_PASS'
