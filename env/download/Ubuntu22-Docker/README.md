# Ubuntu 22 Docker 离线开发环境

Neovim 使用说明见 [Neovim 插件与快捷键使用手册](Neovim插件与快捷键使用手册.md)，包含本镜像的完整插件清单、编辑与搜索、C/C++ 补全、GDB 调试、Git、tmux 和离线配置维护。

目标机需要 Linux x86_64、已运行的 Docker Engine 和 Compose 插件。本交付已新增 Docker Engine 离线依赖，裸机先阅读 00-裸机离线部署.md。
镜像构建用 Ubuntu Base 22.04 和原离线依赖，不依赖 Docker Hub；构建阶段安装系统依赖并创建普通用户 dev（UID 1000），避免原安装器拒绝 Docker 默认 root 的问题。

```bash
sha256sum -c SHA256SUMS
docker load -i cpp-dev-ubuntu22.tar
mkdir -p workspace
# workspace 应由 UID 1000 拥有；不同 UID 的目标机需管理员调整此专用目录权限。
docker compose up -d
docker compose exec dev bash
```

容器内：
```bash
source ~/.local/share/cpp-dev/env.sh
cp -r /opt/dev-env-setup/examples/cpp-demo /workspace/demo
cd /workspace/demo
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug
cmake --build build
ctest --test-dir build --output-on-failure
bash ~/.local/share/cpp-dev/scripts/start-dev-session.sh "$PWD"
```

Harness 单独运行，发布虚拟机端口 8080。执行 `docker compose logs harness` 查看认证链接，将链接中的容器 IP 换成虚拟机 IP，保留 token。只在可信局域网使用 HTTP；防火墙/NAT 需允许客户端到达 8080。
默认只读，模型凭据通过 Web 配置；真实模型调用仍需要网络。会话保存在 harness-state volume。不要使用 `docker compose down -v`，该命令会删除会话卷。
代码在 workspace 宿主目录，停止或重建容器不会删除代码。IDE 和 Harness 独立运行，同一时刻的写入 Agent 必须分配独立 worktree。

自检：`docker compose exec dev bash /opt/dev-env-setup/verify.sh`。
GDB attach 可能受容器与内核 ptrace 权限限制，不默认使用 privileged 或关闭 seccomp。真实 Agent 编排和模型调用需凭据另行验收。
完整自动验证结果见 verification.log；构建记录见 build.log。
