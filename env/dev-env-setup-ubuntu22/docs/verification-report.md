# 实际验收报告

日期：2026-11-14（北京时间）。目标 Ubuntu 22.04 LTS x86_64。

已在 Windows 的 WSL2 中创建独立 Ubuntu Base 根目录构建，并在另一个全新根目录中通过 `unshare --net` 禁用网络，实际执行本地依赖安装、普通用户部署、自检和重复安装。全部自动验收通过。该结果不等于目标虚拟机的交互验收。

| 组件 | 实际版本 | 来源 |
|---|---|---|
| Neovim | 0.12.6 | 官方 GitHub Release |
| LazyVim | 16.0.2 | 官方 tag；lazy-lock.json 固定提交 |
| GCC/G++ | 13.3.0 | Ubuntu jammy 软件包 |
| Clang/clangd | 18.1.3 | Ubuntu jammy 软件包 |
| GDB | 15.1 | Ubuntu jammy 软件包 |
| Git | 2.43.0 | Ubuntu jammy 软件包 |
| CMake / Ninja | 3.28.3 / 1.11.1 | Ubuntu jammy 软件包 |
| tmux | 3.4 | Ubuntu jammy 软件包 |
| Lazygit | 0.66.3 | 官方 GitHub Release |
| Node.js / npm | 24.22.3 / 11.19.1 | Node.js 官方二进制 |
| tree-sitter CLI | 0.27.2 | 官方 GitHub Release |
| DeepSeek Harness | 0.2.2-rc.1 | 官方 npm 包及 package-lock.json |

完整版本输出见 actual-versions.txt，系统包见 apt-installed.tsv，插件见 ../config/nvim/lazy-lock.json。
各项目 Star/Fork、最新 Release、活跃度、查询日期与官方 URL 见 [project-sources.md](project-sources.md)，原始证据为 sources.json 和 upstream/。

## 通过项

- 全新 Ubuntu 离线 APT 安装，payload 全部 SHA256 校验通过；普通用户安装成功；同包重复运行幂等。
- Neovim 启动、clangd 附加、跨文件定义/引用、补全协议响应、重命名编辑、格式化、实时错误诊断、C++ parser。
- gitsigns 检测修改行；临时仓库 Git 初始化、暂存、提交；Lazygit 二进制运行。
- CMake/Ninja 构建与两项 CTest 测试通过，包含溢出边界和工作线程。
- GDB DAP 真实协议：launch、条件断点、线程、局部变量、监视表达式、调用栈、栈帧、next/stepIn/stepOut、continue。
- tmux 创建、分屏、窗口与 edit/build/git/agent 四窗口布局。
- Harness 以 UID 65534 启动，loopback 认证后 HTTP 200；Node 原生 PTY 实际启动 Shell。
- Git 独立 worktree/分支创建、构建测试门禁、diff 哈希和待人工审批记录。此项是脚本测试，并非真实模型修改。
- ShellCheck warning 级检查通过。

证据：logs/offline-install.log、logs/offline-verification/results.txt 及对应逐项日志、logs/linux-acceptance.log、logs/harness-web.log（已脱敏）、logs/native-pty.log、logs/worktree.log。

## 修复过的问题

初始构建缺 tree-sitter CLI，已补入并编译 10 种解析器。GDB 启动时序通过先停 main 处理。
APT --no-download 需要本地包进入缓存，已修正。测试根目录权限及 Web 认证 Cookie 流程已修正。
npm 限制部分安装脚本；已审阅并执行上游 PTY helper 执行位修复，原生模块加载和真实 PTY 均通过。
阶段日志可能保留首次失败记录，以最终断网验收记录为准。

## 未完成及限制

- 未取得目标虚拟机连接：真实 SSH detach/断线重连、终端按键/色彩、交互调试 UI、attach/ptrace、Lazygit 分支冲突处理仍需目标机人工验证。
- Web 验证为真实认证 HTTP 检查，不是完整浏览器交互或模型任务检查。
- 无模型凭据：未执行真实两名只读 Agent 并行、Agent 实际修改 worktree、官方 Workflow/Teams 真实任务。
- 官方 Workflow 示例仅核对文档，未用模拟结果冒充成功。费用硬预算与完整任务 supervisor 尚未实现，默认模型预算 0，自动模型执行关闭。
- Teams 不提供 worktree 隔离；写入任务必须显式分开工作目录。源码 master 与 npm RC 可能存在差异，实际 CLI 和包配置优先。
- 本包不含 Ubuntu 安装 ISO 或 DeepSeek 模型权重。云模型调用仍需网络；基础开发流程可离线。

下一步：搬运压缩包，在目标虚拟机执行 install.sh --system、verify.sh；按 keybindings.md 做人工验收。之后在受控配置中录入凭据并配置费用硬限额，按 examples/multi-agent/README.md 完成真实模型验收。

## 8080 直连调整

按用户后续要求，启动脚本默认选择第一块网卡 IP，端口 8080；支持 DSH_HOST 显式选择，保留 token 认证。前述 loopback 记录为原版本验收。直连测试记录另见 logs/harness-direct-test.txt；目标 VM 的网络模式和防火墙需部署时配置。
