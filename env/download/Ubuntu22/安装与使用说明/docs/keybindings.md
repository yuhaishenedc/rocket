# 快捷键与交互验收

Leader 为空格；以下沿用当前 LazyVim Extra 的实际配置，F 键是本包增加的正常模式映射。

| 功能 | 按键/入口 |
|---|---|
| 开始/继续 | F5；Space d c |
| 断点/条件断点 | F9；Space d b / Space d B |
| Step over / into / out | F10 / F11 / Shift+F11；Space d O / d i / d o |
| 停止/REPL | Space d t / Space d r |
| 调试 UI、变量、栈、线程、Watches | Space d u；在面板选择项目 |
| 表达式求值 | Space d e，或 UI Watches 添加表达式 |
| 定义/引用 | g d / g r；clangd 附加后可用 |
| 重命名/格式化 | Space c r / Space c f |
| 文件浏览/找文件/全局搜索 | Space e / Space f f / Space / |
| Lazygit | Space g g，或独立窗口执行 lazygit |
| gitsigns hunk | Space g h 打开 which-key 提示，选择预览/暂存/回退 |

实际功能可用 `:verbose nmap <F5>`、`:Lazy`、`:LspInfo`、`:checkhealth` 检查。
Shift+F11 可能被 Windows 终端或虚拟机宿主拦截，备用 Space d o 不依赖该转义序列。
不配置 Neovim 与 tmux 的 Ctrl+h/j/k/l 联动，避免覆盖编辑器内窗口和终端输入行为。

tmux 前缀 Ctrl+b；`|` 左右分屏，`-` 上下分屏，方向键移动，n/p 换窗，d detach。
SSH 恢复步骤：启动专用会话，在 build 窗口运行长任务，detach，断开 SSH，重新连接，
执行 `tmux -L cpp-dev attach -t cpp-dev`，确认任务输出仍在。该真实跨 SSH 检查尚未在目标机执行。

人工验收：在 math.cpp 断点处检查 a/b/result；设 `a == 20` 条件，切换线程与调用栈，添加 `a+b` Watch；
测试 launch 和 attach。对 main.cpp 制造语法错误，确认诊断、gd/gr 和补全菜单；修复后重建。
在临时 Git 仓库中修改文件确认 gitsigns 标记、Lazygit diff/暂存/提交/分支/冲突处理，勿用真实未备份工程做破坏性测试。
