# Ubuntu 22.04 离线 C/C++ 终端开发环境

目标：Ubuntu 22.04 LTS **x86_64** 普通用户，适合 SSH 开发。制作日期：2026-11-14（北京时间）。
这是安装到现有 Ubuntu 虚拟机的开发工具包，**不是可引导的 Ubuntu 安装 ISO**。
Windows 只负责制作和搬运；不要在 PowerShell 中直接执行 `.sh`。

## 离线安装

将整个 `dev-env-setup` 目录（必须包含 `payload/`）复制到虚拟机本地磁盘。
推荐 ext4；不要直接安装到不保留 Linux 符号链接/权限的 Windows 共享目录。
系统建议 4 vCPU、8 GB RAM，至少 8 GB 可用空间。

```bash
cd ~/dev-env-setup
bash install.sh --system
source ~/.local/share/cpp-dev/env.sh
bash verify.sh
```

`--system` 通过 sudo 安装本地 `.deb`，APT 会显示变更并要求确认；使用 `--no-download`，缺包直接失败，不偷偷联网。
若系统依赖已具备，可省略 `--system`。日常编辑、调试、编译及 Harness 不需要 sudo。
不要将整份安装脚本以 root 执行。目标版本或架构不匹配时安装会拒绝执行。
依赖下载版本若比目标机旧，APT 可能拒绝；不要强制降级，应使用匹配目标机的新包重建。

部署使用独立 `NVIM_APPNAME=cpp-dev-nvim`：配置位于 `~/.config/cpp-dev-nvim/`，
插件位于 `~/.local/share/cpp-dev-nvim/`，工具位于 `~/.local/share/cpp-dev/runtime/`。
不会改写原有 `~/.config/nvim`、`~/.tmux.conf`、Shell 启动文件、Git 全局身份或已有工程。
每个新终端先 `source ~/.local/share/cpp-dev/env.sh`；需要时自行将这一行加入 Shell 配置。
相同包重跑不重复安装；已有不同部署会停止，只有显式 `--replace-with-backup` 才会备份并替换专用目录。
备份清单位于 `~/.local/share/cpp-dev/backups/<时间>/restore.tsv`。

手动安装顺序：先核验 `payload/SHA256SUMS`，安装 `payload/debs/*.deb`，
再解开 `runtime.tar.gz` 与 `nvim-data.tar.gz`，复制配置，并按 `install.sh` 的路径生成环境变量。
推荐直接使用脚本，避免遗漏本地插件、解析器或 npm 原生依赖。

## 开始 C/C++ 开发

```bash
source ~/.local/share/cpp-dev/env.sh
cp -a ~/dev-env-setup/examples/cpp-demo ~/cpp-demo
cd ~/cpp-demo
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
cmake --build build
ctest --test-dir build --output-on-failure
./build/cpp-demo
bash ~/.local/share/cpp-dev/scripts/start-dev-session.sh "$PWD"
```

tmux 的 `edit` 运行 Neovim；`build` 用于构建/测试/交互 Shell；`git` 运行 Lazygit；`agent` 留给 Harness。
使用独立 tmux socket `cpp-dev`，重连命令为 `tmux -L cpp-dev attach -t cpp-dev`。
前缀 `Ctrl+b`，`d` 断开、`n/p` 切窗、`|/-` 分屏、方向键换面板。
不会自动启动会产生模型费用的任务。没有 TPM、toggleterm 或非官方编辑器桥接插件。

clangd 从 `.clangd` 中找到 `build/compile_commands.json`；已有工程也可以提供真实编译数据库。
`build/` 和数据库链接不提交 Git。Makefile 工程可继续使用原来的 Makefile。
Nerd Font 是 Windows 本地终端的可选字体；图标异常不影响编译或语言服务。

调试：F9 断点，F5 选择 GDB launch，输入程序路径、工作目录和 **JSON 字符串数组**形式的参数。
先停在 main，随后 F5 继续；F10/F11/Shift+F11 单步。
`<Space>dB` 条件断点，`<Space>du` 调试面板，`<Space>de` 表达式，`<Space>dt` 停止。
Attach 选择 GDB attach 和 PID。系统 ptrace 限制可能禁止附加非子进程；不自动修改内核安全配置。
本包以 GDB DAP 为主，未把 CodeLLDB/LLDB 当作已验证替代品。
详细快捷键和人工验收见 [keybindings.md](docs/keybindings.md)。

Lazygit 可独立运行：`lazygit`。Space 暂存、`c` 提交、Tab 切面板，`?` 查看当前版本帮助。
冲突处理和丢弃修改前先审查 Diff；提交身份由你自行配置，安装器不设全局用户名/邮箱。

## DeepSeek Harness

程序和 npm 依赖随包提供，不使用在线 `npx latest`：

```bash
source ~/.local/share/cpp-dev/env.sh
bash ~/.local/share/cpp-dev/scripts/start-harness.sh ~/cpp-demo
```

默认监听虚拟机第一块网卡的 IP，端口 **8080**。Windows 浏览器直接访问启动时打印的完整链接，例如 `http://192.168.1.50:8080/?token=...`；首次认证需要 token，不要分享该链接。
多网卡时显式选择可从 Windows 到达的 IP：

```bash
DSH_HOST=192.168.1.50 DSH_PORT=8080 bash ~/.local/share/cpp-dev/scripts/start-harness.sh ~/cpp-demo
```

官方 CLI 要求具体网卡 IP，不接受 `0.0.0.0` 通配地址。VM 应使用可达的桥接/Host-only 网络；NAT 模式需在虚拟化软件配置 TCP 8080 到虚拟机 8080 的端口转发。
若 UFW 已启用，可由管理员限定客户端 IP 放行：`sudo ufw allow from <Windows-IP> to any port 8080 proto tcp`。安装器不会自动修改防火墙。
HTTP 直连适用于可信局域网；跨不可信网络应使用 TLS（官方 `--tls-cert/--tls-key`）或 SSH 隧道。恢复 loopback 可设置 `DSH_HOST=127.0.0.1`。
已有旧版本的用户无需重装工具：备份已安装的 `scripts/start-harness.sh`，再将新包同名脚本复制过去。旧安装器的同包判断仅针对 payload，因此仅重跑 install.sh 不会更新此脚本。

本包默认 `read-only`；批准写入独立 worktree 后，显式设置 `DSH_PERMISSION_MODE=workspace-write` 再启动。
首次进入 Settings → Models 配置模型，再 Choose workspace 选定工程。凭据只在目标机受控目录配置，
不放入本仓库、Shell 历史或验收日志。`DSH_HOME` 默认 `~/.local/share/cpp-dev-harness`，权限 700。

**离线安装不等于离线大模型。** 包内不包含 DeepSeek 模型权重；调用云 API 需要联网和有效凭据。
完全隔离网络仍可编辑、调试、编译、Git、tmux；本地模型端点的协议兼容性需要另外验收。
Harness 仍是 Developer Preview，版本固定为 `0.2.2-rc.1`；升级必须重新制作并测试整包。
停止 Harness 不影响编辑器；关闭 Neovim 也不会停止 Harness。

官方入口为 `dsh web`，CLI 和模式以 `docs/upstream/dsh-*-help.txt` 的实测输出为准。
Workflow 是模型调用工具，不是臆造的 `dsh workflow` 子命令。
Agent Teams 按官方当前 UI 启用，默认不启用；具体限制及多 Agent 示例见
[examples/multi-agent/README.md](examples/multi-agent/README.md)。
没有真实凭据时，模型分析、真实子智能体执行和计费验收均为未完成。

## 来源、锁定与离线材料

`docs/sources.json` 保存官方 GitHub API 查询得到的 Star/Fork、提交、Release 和查询日期；
`docs/upstream/` 保留原始响应。`docs/artifact-sources.json` 记录二进制下载 URL、大小和 SHA256。
`config/nvim/lazy-lock.json` 锁定插件提交；`config/package-lock.json` 锁定 Harness npm 依赖；
`docs/apt-installed.tsv` 记录构建机包版本，`payload/debs/` 保存实际包，`payload/SHA256SUMS` 校验全部载荷。
完整版本与实测状态见 [verification-report.md](docs/verification-report.md)。
Ubuntu 包由 Ubuntu 签名 APT 索引获取；Node/Lazygit 使用官方校验表核验。
本地 SHA256 清单用于搬运损坏检测，不等于第三方签名。

联网重建：在专用 Ubuntu 22.04 构建环境中依次运行 `scripts/research.py`、`scripts/fetch-artifacts.py`，
然后用 root 运行 `scripts/bootstrap-build.sh`。这些脚本需要网络，不能在离线目标机上代替 install.sh。
更新元数据并不自动批准版本升级；脚本中固定版本需人工同步审核。原始源码归各上游许可证所有，随包保留许可证。

## 回滚与排错

退出所有专用编辑器/Harness 会话；新开未 source 环境的终端即可继续使用原配置。
需要恢复专用旧版本时，先将当前专用目录改名留存，再按 `restore.tsv` 把备份移回原路径。
安装器不会自动卸载系统依赖，因为这些包可能也被其他工程使用。

- `nvim` 启动缺插件：确认整个 payload 已复制、校验成功且 source 了 env.sh；不要在离线机执行 Lazy update。
- 补全失效：确认构建成功、编译数据库路径正确，查看 `:LspInfo` 与 `:checkhealth`。
- 调试未命中：使用 Debug 构建、确认路径；先在 main 停止，继续到断点。日志由 verify.sh 保存。
- Shift+F11 无反应：终端可能截获按键，使用 `<Space>do`；色彩以终端实际支持为准。
- Harness 启动失败：看 CLI 帮助及日志，单独修复，不要改动 Neovim 依赖。
- 缺包/系统版本冲突：保留 APT 错误，回到联网构建机重建依赖，不执行强制降级或全系统升级。

安全与验收细节见 [security.md](docs/security.md)、[architecture.md](docs/architecture.md)、
[environment-report.md](docs/environment-report.md)。
