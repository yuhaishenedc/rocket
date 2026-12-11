# 架构与阶段

```text
Ubuntu 22.04 x86_64
  system packages: GCC/Clang, clangd, GDB, CMake/Ninja, Git, tmux, rg/fd
  user runtime: Neovim + LazyVim; Node + pinned Harness; Lazygit
  tmux socket cpp-dev: edit | build | git | agent
  Neovim: clangd Extra + DAP Extra, GDB adapter, gitsigns, default Snacks picker
  Harness: independent process, private DSH_HOME, VM interface IP:8080 + token authentication
  agent runs: clean base -> independent implementer/tester worktrees -> build/test/diff -> human approval
```

P0：先探测，再离线 APT 依赖安装，最后部署独立用户配置。保留原配置，通过 NVIM_APPNAME 与独立 tmux socket 隔离。
P1：官方 starter，固定 LazyVim release，完整插件提交锁，clangd 与系统工具配合；禁用 Mason 自动下载。
P2：LazyVim DAP Extra 提供 UI 和常用映射，仅自定义 GDB 适配器及 F 键。停在 main 后继续。
P3：不引入额外终端管理插件；构建在 Shell/tmux 执行；无跨 Neovim/tmux 的 Ctrl+h/j/k/l 定制。
P4：Harness 固定 npm 版本并随包带 node_modules/native payload；独立停启。CLI 从实际 --help 验证。
P5：本地 worktree 创建和测试门禁可运行，官方模型驱动子智能体、Workflow 和 Teams 的真实任务验收需要凭据。

所有构建产物分三层锁定：Ubuntu deb 文件+哈希、上游 release 二进制+哈希、插件及 npm 锁文件。
插件用 LazyVim 默认 Snacks picker；不强制 Telescope。未安装 dsh.nvim、TPM、toggleterm。
tree-sitter CLI 和已编译的 10 种语法解析器随包提供，blink 使用 Lua fuzzy 实现避免首次启动下载原生库。

完整离线发行包在 Windows 上保留为目录与 tar.gz；tar 保存 Linux 符号链接和执行位。
目标机不运行 npm install、Lazy sync、Mason install 或在线 curl 安装脚本。
升级在联网制作机重建完整包，保留旧包和目标机专用配置备份后显式切换。
