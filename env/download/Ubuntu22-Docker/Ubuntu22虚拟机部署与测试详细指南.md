# Ubuntu 22.04 虚拟机部署与测试 Docker 开发环境

更新时间：2026-11-16。适用于本目录的 `cpp-dev:ubuntu22-20261116` 镜像。
下面的输出是判定标准或示例，不代表你的虚拟机已通过验收。
除标注 Windows 或“容器内”外，命令都在 **Ubuntu 虚拟机终端**执行。

## 1. 检查虚拟机

建议分配 4 vCPU、8 GB 内存、至少 15 GB 可用磁盘。

```bash
cat /etc/os-release
uname -m
df -h / /var/lib
id
hostname -I
```

预期：Ubuntu 22.04、`x86_64`；磁盘空间充足。记录可从 Windows 访问的虚拟机 IP，例如 `192.168.1.50`。
本镜像不适用 ARM64 虚拟机。镜像不包含 Ubuntu 内核，使用虚拟机宿主的 Linux 内核。

网络可选桥接或 Host-only；NAT 模式根据虚拟化软件配置宿主端口到虚拟机 TCP 8080 的转发。
如果只有完全离线网络，基础开发可用，云模型 API 不可用。

## 2. 检查 Docker，已安装则跳过安装

```bash
sudo docker version
sudo docker compose version
sudo systemctl is-active docker
```

预期：Docker 同时显示 Client 与 Server；Compose 显示版本；服务显示 `active`。
若普通用户执行报 socket permission denied，先用 sudo，不要修改 socket 为全员可写。

### 2.1 尚未安装 Docker：联网安装

本目录已新增 docker-engine-offline 完整离线依赖。裸机优先执行 `sudo bash install-docker-offline.sh`，详见 00-裸机离线部署.md。以下联网安装步骤仅作为可选参考，已完成离线安装的用户跳过。
已有 Docker 工作负载时不要直接卸载冲突包；先由管理员评估。新虚拟机可先检查：

```bash
dpkg -l docker.io docker-compose docker-compose-v2 podman-docker containerd runc 2>/dev/null
```

没有相关已安装包可继续；存在冲突安装时参照官方安装文档处理。

```bash
sudo apt update
sudo apt install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: jammy
Components: stable
Architectures: amd64
Signed-By: /etc/apt/keyrings/docker.asc
EOF
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo systemctl enable --now docker
sudo docker version
sudo docker compose version
```

预期：安装完成，Client/Server 都可查询。这里不固定 Docker Engine 版本；记录实际版本供排错。镜像工具版本已固定。
安装依据：[Docker Ubuntu 官方文档](https://docs.docker.com/engine/install/ubuntu/)。

### 2.2 可选：普通用户管理 Docker

```bash
sudo usermod -aG docker "$USER"
```

完全退出当前登录/SSH，再重新登录，执行：

```bash
id -nG
docker version
```

预期：组列表有 docker，命令无需 sudo。Docker 组具有接近 root 的管理权限，仅为可信账户配置。
不加入组也可以，后续所有宿主机 `docker ...` 命令前加 sudo；容器内部开发仍是普通用户。
参考：[Docker 用户权限说明](https://docs.docker.com/engine/install/linux-postinstall/)。

## 3. 搬运离线文件

将整个 Ubuntu22-Docker 目录或 ZIP 复制到虚拟机本地 ext4 磁盘，例如 `~/offline/Ubuntu22-Docker`。
不要直接在只读光盘或 Windows 共享盘上运行 Compose 项目。用 Ubuntu 文件管理器解压 ZIP 也可以。
若选择命令行解压且已有 unzip：

```bash
mkdir -p ~/offline
unzip ~/Downloads/Ubuntu22-Docker.zip -d ~/offline
cd ~/offline/Ubuntu22-Docker
ls -lh
```

ZIP 内层目录随你的打包方式而异，实际 cd 到包含 compose.yaml 的目录。
预期至少看到 `cpp-dev-ubuntu22.tar`（约 1.55 GiB）、compose.yaml、README.md、SHA256SUMS。
完整目录另含构建材料，**部署时不需要 docker build**。

## 4. 校验与导入

```bash
sha256sum -c SHA256SUMS
docker load -i cpp-dev-ubuntu22.tar
docker image ls cpp-dev
docker image inspect cpp-dev:ubuntu22-20261116 --format '{{.Os}}/{{.Architecture}}'
```

预期：清单项目均为 OK；导入显示 `Loaded image: cpp-dev:ubuntu22-20261116`；架构为 `linux/amd64`。
校验失败先重新复制文件。若只搬了部署必需文件，可仅检查镜像：

```bash
grep '  cpp-dev-ubuntu22.tar$' SHA256SUMS | sha256sum -c -
```

不要修改镜像 tar 内容；它由 docker load 读取，不需要手工解压。

## 5. 准备代码目录和权限

```bash
mkdir -p workspace
id -u
stat -c '%u:%g %a %n' workspace
```

镜像中的 dev 用户 UID/GID 为 1000:1000。若宿主用户也是 1000，通常无需调整。
若不同，且 workspace 是本次新建的专用空目录：

```bash
sudo chown 1000:1000 workspace
```

不要对已有真实项目盲目递归 chown。不要使用 chmod 777 作为通用修复。

## 6. 启动服务

```bash
docker compose config --quiet
docker compose up -d
docker compose ps
docker compose exec dev id
docker compose exec dev bash -c 'touch /workspace/.write-check && rm /workspace/.write-check'
```

预期：配置检查无输出；dev/harness 都显示 Up；harness 有 8080->8080/tcp 映射；id 显示 uid=1000(dev)；写入检查无错误。
Compose 使用 pull_policy: never，不会自动从网络拉取应用镜像。
如果服务退出：`docker compose logs --tail 80 dev harness`。日志可能含 token，分享前脱敏。

## 7. 自动验收

```bash
docker compose exec dev bash /opt/dev-env-setup/verify.sh
echo $?
```

预期：退出码 0，输出 16 项 PASS，包括 nvim、Git 操作、configure/build/ctest、clangd、nvim-integration、search、dap、lazygit、tmux 与 session-layout。
最后的 MANUAL 行表示交互/模型项目需人工验证，不表示自动测试失败。
报告路径形如 `/home/dev/cpp-dev-verification-时间`。
保存报告到宿主机（将路径换成实际输出）：

```bash
docker compose cp dev:/home/dev/cpp-dev-verification-实际时间 ./vm-verification
```

有 FAIL 时读取对应日志，不要跳过后宣称通过。

## 8. 手动编译与测试

```bash
docker compose exec dev bash
```

以下在**容器内**执行：

```bash
source ~/.local/share/cpp-dev/env.sh
# 仅首次执行；已有 demo 时跳过复制
cp -r /opt/dev-env-setup/examples/cpp-demo /workspace/demo
cd /workspace/demo
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug
cmake --build build
ctest --test-dir build --output-on-failure
./build/cpp-demo
```

预期：构建成功；2 项测试通过；程序打印 `answer=42`。宿主 workspace/demo 内能看到源码和 build。
原有工程可挂载到 workspace 后采用自己的构建命令，不强制迁移为示例结构。

## 9. 编辑器、调试和 tmux

仍在容器 `/workspace/demo` 内：

```bash
bash ~/.local/share/cpp-dev/scripts/start-dev-session.sh "$PWD"
```

预期：edit/build/git/agent 四窗口。编辑器执行 `:e src/math.cpp`，将光标移到函数内，F9 设断点。
F5 选 GDB launch，程序填 `/workspace/demo/build/cpp-demo`，工作目录填 `/workspace/demo`，参数填 `[]`。
先停 main，再 F5 继续；检查断点、F10/F11/Shift+F11、变量和栈。Space d u 切换调试 UI。
终端截获 F 键时使用 LazyVim 的 Space d 菜单。Attach 另受 ptrace 限制，不能用 launch 通过代替 attach 验收。

Ctrl+b 后按 n/p 切窗，d detach。恢复：

```bash
tmux -L cpp-dev attach -t cpp-dev
```

SSH 断开再连接后，重新 `docker compose exec dev bash`，再 attach；只要容器未停止，tmux 会话应仍在。
**容器停止或重建后 tmux 进程不会保留**，项目文件仍在宿主 workspace。
git 窗口若提示不是 Git 仓库属正常：示例未初始化。需要时在 demo 内 git init，并仅为该仓库配置自己的提交身份。

## 10. Harness 8080 访问与验收

回到虚拟机宿主终端，在 Compose 目录执行：

```bash
docker compose port harness 8080
docker compose logs --tail 30 harness
hostname -I
```

预期端口输出 `0.0.0.0:8080` 或等效映射；日志有含 `?token=...` 的启动 URL。
将该 URL 的**容器 IP**改为**虚拟机 IP**，保留端口与 token，用 Windows 浏览器访问，例如：
`http://192.168.1.50:8080/?token=...`。
普通无 token 请求可能返回 401，这是认证保护，不代表服务坏了。

Windows PowerShell 检查网络：

```powershell
Test-NetConnection 192.168.1.50 -Port 8080
```

预期 `TcpTestSucceeded : True`。若为 False，检查 VM 桥接/Host-only/NAT 转发、IP 与网络访问策略。
Docker 发布端口可能绕过 UFW 常规规则，不能仅凭 ufw deny 判断端口已隔离。当前 Compose 发布所有宿主接口；需要限制时使用可信网络、上游防火墙或管理员配置 Docker 对应转发规则。
依据：[Docker 官方防火墙说明](https://docs.docker.com/engine/install/ubuntu/#firewall-limitations)。

页面中先设置模型，再选择 `/workspace/demo`。可用只读任务“解释这个工程及测试结构”测试模型连接。
页面打开与模型任务成功是两项不同验收。云模型要求有效凭据及外网，离线镜像不含模型权重。
默认权限 read-only；真实写入任务须先配置独立 worktree 和审批，不要直接让多个写入 Agent 操作同一路径。

## 11. 持久化与独立重启

在宿主工作目录执行：

```bash
printf 'persistent-check\n' > workspace/persistent-check.txt
docker compose restart harness
docker compose exec dev cat /workspace/persistent-check.txt
docker compose down
docker compose up -d
docker compose exec dev cat /workspace/persistent-check.txt
```

预期两次均显示 persistent-check；Harness 配置及会话仍保存在命名卷。重启后重新查看认证 URL，不假定旧 token 永久有效。
重启 Harness 不应停止 dev。不要执行 `down -v`，它会删除状态卷。
保持同一目录和 Compose 项目名，否则可能生成另一个新卷，看起来像配置丢失。
编辑器用户目录目前未挂载独立卷：容器内临时改动的编辑器配置在重建后会丢失；长期定制请另做备份或设计专用配置挂载，不要直接覆盖整个 /home/dev 而隐藏镜像内工具。

## 12. 排错表

| 现象 | 检查/处理 |
|---|---|
| Cannot connect to Docker daemon | sudo systemctl status docker；确认启动成功 |
| Docker socket permission denied | 使用 sudo 或重新登录激活 docker 组 |
| 镜像不存在、离线启动失败 | docker image ls；重新 docker load，核对 tag |
| workspace Permission denied | 检查目录 UID，容器用户固定 1000；不要全盘 chmod |
| 8080 already allocated | sudo ss -ltnp 查看占用；确认占用者后再停止对应服务 |
| Web 401 | 使用启动日志的完整 token 链接，不要只输根地址 |
| Web 可访问但 Agent 报错 | 检查模型配置、API 网络、额度和权限；不属于镜像导入失败 |
| GDB attach 失败 | 收集具体错误，检查 ptrace/容器策略；不直接加 privileged |
| nvim 不显示补全 | source 环境，确认 build/compile_commands.json，查看 :LspInfo |
| down/up 后配置像丢失 | 检查 Compose 项目名及命名卷；不要删除卷排错 |

部署验收记录至少包含：Ubuntu/架构、Docker/Compose 版本、镜像校验结果、自动自检报告、手动断点、8080 页面、模型任务状态、重建后数据保留情况。
制作机曾通过 Docker Desktop Linux Engine 的自动测试；目标 Ubuntu VM 仍须依照本说明实际执行，不把制作机日志视为目标机验收结果。
