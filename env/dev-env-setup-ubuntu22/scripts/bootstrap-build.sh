#!/usr/bin/env bash
set -euo pipefail
[[ $EUID == 0 ]] || { echo 'Run in a Linux builder as root'; exit 1; }
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
BUILD=/var/tmp/cpp-offline-jammy-20261114
mkdir -p "$BUILD" "$ROOT/payload/debs" "$ROOT/docs/logs"
exec > >(tee "$ROOT/docs/logs/bootstrap.log") 2>&1
if [[ ! -e "$BUILD/root/etc/os-release" ]]; then
  curl -fL --retry 3 https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/ubuntu-base-22.04.5-base-amd64.tar.gz -o "$BUILD/base.tar.gz"
  curl -fL --retry 3 https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/SHA256SUMS -o "$BUILD/SHA256SUMS"
  expected=$(awk '/ubuntu-base-22.04.5-base-amd64.tar.gz$/ {print $1}' "$BUILD/SHA256SUMS")
  [[ -n "$expected" ]]; echo "$expected  $BUILD/base.tar.gz" | sha256sum -c -
  mkdir -p "$BUILD/root"
  tar -xpf "$BUILD/base.tar.gz" -C "$BUILD/root"
fi
cp -L /etc/resolv.conf "$BUILD/root/etc/resolv.conf"
mkdir -p "$BUILD/root/bundle"
mountpoint -q "$BUILD/root/bundle" || mount --bind "$ROOT" "$BUILD/root/bundle"
for p in dev proc sys; do
  mountpoint -q "$BUILD/root/$p" || mount --rbind "/$p" "$BUILD/root/$p"
  mount --make-rslave "$BUILD/root/$p"
done
printf '#!/bin/sh\nexit 101\n' > "$BUILD/root/usr/sbin/policy-rc.d"
chmod +x "$BUILD/root/usr/sbin/policy-rc.d"
chroot "$BUILD/root" /bin/bash /bundle/scripts/build-in-chroot.sh
chroot "$BUILD/root" /bin/bash /bundle/scripts/stage-runtime.sh
chroot "$BUILD/root" /bin/bash /bundle/scripts/finish-runtime.sh
chroot "$BUILD/root" /bin/bash /bundle/scripts/test-builder.sh
chroot "$BUILD/root" /bin/bash /bundle/scripts/pack-payload.sh
chroot "$BUILD/root" /bin/bash /bundle/scripts/finalize-runtime.sh
