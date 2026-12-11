# 实施环境探测

查询日期：2026-11-14，Asia/Shanghai。

本次宿主机为 Windows，Shell 为 PowerShell，工作目录 `D:\obsdian\制导学习\env`。
最初 env 为空；未找到任务书命名的 Markdown 文件，按用户消息中的完整要求实施。
工作区及 env 未发现适用的 AGENTS.md。未修改用户原有 Neovim、tmux、Shell 或 Git 全局配置。

探测到 Git for Windows、WSL2、Docker 客户端。Docker daemon 未运行，未启动或重配置 Docker。
WSL Ubuntu 初始状态 Stopped，启动后为 Ubuntu 22.04.5 LTS、x86_64，
内核 `6.18.54.1-microsoft-standard-WSL2`。用户 luobo，UID 1000，属于 sudo 组；
`sudo -n true` 要求密码。可通过 WSL 的 root 入口创建独立构建根目录。
这不是用户的目标虚拟机，也不是通过 SSH 连接的验收环境。

GitHub API、GitHub release/codeload、Ubuntu archive/security 和 npm registry 可访问。
WSL 提示 Windows localhost 代理不能直接用于其 NAT 网络；实际下载使用成功的连接。
未记录代理值、API key 或用户私人配置内容。未使用或索取模型凭据。

Linux 构建根目录：`/var/tmp/cpp-offline-jammy-20261114/root`，由官方 Ubuntu Base
22.04.5 amd64 创建。选择这一已知基础镜像便于覆盖同系列旧点版本，安装包使用实施时 jammy 更新源。
构建阶段仅在该根目录安装包，挂载 /dev、/proc、/sys 及 bundle 以便真实编译/调试。
chroot 是构建边界，不是恶意代码安全沙箱。

完整包版本见 `apt-installed.tsv`；官方二进制及 Node/npm 版本见最终验收报告。
目标机由 `install.sh` **先运行** `scripts/probe.sh`，报告保存到专用 prefix 的 reports 目录，
然后才修改系统依赖。探测覆盖发行版、架构、内核、Shell、SSH、sudo、工具版本、已有配置和代理是否设置。
默认不发起网络探测；显式 `PROBE_NETWORK=1` 才检查 GitHub/npm。

GDB 是否支持 DAP 不是仅凭版本判断：`test-dap.py` 已实际启动 `gdb --interpreter=dap`，
发送初始化、启动、断点、线程、栈、变量、单步和继续请求，日志在 `logs/linux-acceptance.log`。
目标虚拟机的 ptrace、终端转义键、SSH 断线恢复及交互页面仍需在目标机复验。
