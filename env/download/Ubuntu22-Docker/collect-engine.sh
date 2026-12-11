#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")" && pwd)
BUILD=$(mktemp -d /var/tmp/docker-jammy.XXXXXX)
chmod 755 "$BUILD"
tar -xpf "$ROOT/ubuntu-base.tar.gz" -C "$BUILD"
cp -L /etc/resolv.conf "$BUILD/etc/resolv.conf"
mkdir -p "$BUILD/output" "$ROOT/docker-engine-offline/debs"
mount --bind "$ROOT/docker-engine-offline" "$BUILD/output"
for p in dev proc sys; do mount --rbind /$p "$BUILD/$p"; mount --make-rslave "$BUILD/$p"; done
trap 'for p in sys proc dev output; do umount -R "$BUILD/$p" || true; done' EXIT
cp "$ROOT/docker-engine-offline/docker.asc" "$BUILD/usr/share/keyrings/docker.asc"
echo 'deb [arch=amd64 signed-by=/usr/share/keyrings/docker.asc] https://mirrors.tuna.tsinghua.edu.cn/docker-ce/linux/ubuntu jammy stable' > "$BUILD/etc/apt/sources.list.d/docker.list"
cat > "$BUILD/collect.sh" <<'INNER'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates
apt-get update
touch /tmp/empty-status
apt-get -y --download-only -o Dir::State::status=/tmp/empty-status install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin iproute2 iptables kmod ca-certificates curl unzip sudo
cp /var/cache/apt/archives/*.deb /output/debs/
cd /output
for f in debs/*.deb; do dpkg-deb -f "$f" Package Version Architecture; done > package-versions.txt
sha256sum debs/*.deb > SHA256SUMS
INNER
chroot "$BUILD" bash /collect.sh > "$ROOT/docker-engine-offline/collection.log" 2>&1
printf '#!/bin/sh\nexit 101\n' > "$BUILD/usr/sbin/policy-rc.d"
chmod +x "$BUILD/usr/sbin/policy-rc.d"
unshare --net chroot "$BUILD" bash -c 'cp /output/debs/*.deb /var/cache/apt/archives/; DEBIAN_FRONTEND=noninteractive apt-get -y --no-download install /output/debs/*.deb; docker --version; docker compose version; docker buildx version' > "$ROOT/docker-engine-offline/offline-install-test.log" 2>&1
echo 'PASS: isolated Ubuntu Base, no-network dependency install and CLI checks' > "$ROOT/docker-engine-offline/result.txt"
