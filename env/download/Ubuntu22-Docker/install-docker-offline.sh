#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")" && pwd)
source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 22.04 && $(uname -m) == x86_64 ]] || { echo 'Requires Ubuntu 22.04 x86_64'; exit 1; }
[[ $EUID == 0 ]] || { echo 'Run: sudo bash install-docker-offline.sh'; exit 1; }
[[ $(ps -p 1 -o comm=) == systemd ]] || { echo 'Run on the Ubuntu VM host, not inside a container.'; exit 1; }
for p in docker.io docker-compose docker-compose-v2 podman-docker containerd runc; do
  if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed'; then echo "Conflict: $p. Have an administrator review the existing installation first."; exit 1; fi
done
cd "$ROOT/docker-engine-offline"
sha256sum -c SHA256SUMS
cp debs/*.deb /var/cache/apt/archives/
apt-get --no-download install "$PWD"/debs/*.deb
systemctl enable --now docker
docker version
docker compose version
docker buildx version
echo 'Docker ready. Continue with sudo docker load and sudo docker compose.'
