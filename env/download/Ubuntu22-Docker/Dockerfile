FROM scratch
ADD ubuntu-base.tar.gz /
ADD ubuntu22.04-cpp-dev-offline-20261114.tar.gz /tmp/package/
RUN set -eux; p=$(find /tmp/package -name install.sh -print -quit); b=$(dirname "$p"); \
    cp "$b"/payload/debs/*.deb /var/cache/apt/archives/; \
    DEBIAN_FRONTEND=noninteractive apt-get -y --no-download install "$b"/payload/debs/*.deb; \
    useradd -m -u 1000 -s /bin/bash dev; \
    mv "$b" /opt/dev-env-setup; chmod -R a+rX /opt/dev-env-setup; \
    su dev -c 'bash /opt/dev-env-setup/install.sh'; \
    rm -rf /opt/dev-env-setup/payload /tmp/package /var/cache/apt/archives/*.deb
ENV HOME=/home/dev DEV_ENV_PREFIX=/home/dev/.local/share/cpp-dev NVIM_APPNAME=cpp-dev-nvim
ENV PATH=/home/dev/.local/share/cpp-dev/runtime/bin:/home/dev/.local/share/cpp-dev/runtime/nvim/bin:/home/dev/.local/share/cpp-dev/runtime/node/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
USER dev
RUN mkdir -p /home/dev/harness-state && chmod 700 /home/dev/harness-state
WORKDIR /workspace
CMD ["sleep", "infinity"]
