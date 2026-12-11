#!/usr/bin/env bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
cp /bundle/payload/debs/*.deb /var/cache/apt/archives/
apt-get -y --no-download install /bundle/payload/debs/*.deb
useradd -m -s /bin/bash cppcheck
su - cppcheck -c 'bash /bundle/install.sh'
su - cppcheck -c 'VERIFY_OUTPUT=/home/cppcheck/verification bash /bundle/verify.sh'
su - cppcheck -c 'bash /bundle/install.sh'
cp -a /home/cppcheck/verification /bundle/docs/logs/offline-verification
echo 'PASS: no-network fresh Ubuntu Base, local APT closure, normal-user deployment, repeat install and automated verification'
