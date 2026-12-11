#!/usr/bin/env bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get install -y python3-dev libgmp-dev libmpfr-dev texinfo
mkdir -p /tmp/gdb-src /tmp/gdb-build
curl -fL --retry 3 https://ftp.gnu.org/gnu/gdb/gdb-15.2.tar.xz -o /bundle/payload/downloads/gdb-15.2.tar.xz
tar -xJf /bundle/payload/downloads/gdb-15.2.tar.xz -C /tmp/gdb-src --strip-components=1
cd /tmp/gdb-build
/tmp/gdb-src/configure --prefix=/opt/cpp-dev/gdb --with-python=/usr/bin/python3 --disable-werror --disable-binutils --disable-ld --disable-gas --disable-gprof --disable-gprofng --without-debuginfod
make -j4
make install
ln -sfn ../gdb/bin/gdb /opt/cpp-dev/bin/gdb
