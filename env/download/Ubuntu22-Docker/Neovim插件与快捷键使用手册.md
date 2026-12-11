# Ubuntu22-Docker：Neovim 插件、快捷键与 C/C++ 使用手册

适用交付包：本目录中的 `compose.yaml` 与镜像 `cpp-dev:ubuntu22-20261116`，Ubuntu 22.04 x86_64。核对日期：2026-12-03。

本手册根据该镜像内的配置和插件源码编写，不是最新版 LazyVim 的通用快捷键表。镜像使用 Neovim 0.12.6、LazyVim 16.0.2，`lazy-lock.json` 锁定 35 个插件条目；插件按需加载，并非启动时全部加载。明确启用的语言和调试 Extra 为 `lang.clangd`、`dap.core`。

## 1. 从哪里进入编辑器

在 **Ubuntu 虚拟机宿主机** 上，进入解压后的 Ubuntu22-Docker 目录：

```bash
sudo docker compose up -d dev
sudo docker compose exec dev bash
```

以下命令在 **dev 容器内** 执行：

```bash
source ~/.local/share/cpp-dev/env.sh
cd /workspace
nvim .
```

容器普通用户是 `dev`。代码放在 `/workspace`，对应宿主机交付目录的 `workspace/`。不要在容器内用 `sudo nvim`，否则会使用另一套用户配置。

实际配置路径：

| 内容 | 容器内路径 |
| --- | --- |
| 应用名称 | `NVIM_APPNAME=cpp-dev-nvim` |
| Neovim 配置 | `/home/dev/.config/cpp-dev-nvim/` |
| 自定义插件配置 | `/home/dev/.config/cpp-dev-nvim/lua/plugins/` |
| 插件锁文件 | `/home/dev/.config/cpp-dev-nvim/lazy-lock.json` |
| 已打包插件 | `/home/dev/.local/share/cpp-dev-nvim/lazy/` |
| 调试配置 | 配置目录下 `lua/plugins/debug.lua` |
| 离线配置 | 配置目录下 `lua/plugins/offline.lua` |

## 2. 先看懂按键与模式

- **普通模式**：按 `Esc` 返回；移动、跳转和多数快捷键在此模式使用。
- **插入模式**：普通模式按 `i`，开始输入代码。
- **可视模式**：普通模式按 `v` 选择字符，`V` 选择整行。
- **命令行模式**：普通模式按 `:`，输入命令后回车。
- 本文的 `Space f f` 表示依次按空格、f、f；不是同时按。`<leader>` 就是空格。
- `Ctrl+h` 表示同时按；`Shift+F11` 同理。`gI` 中的 `I` 是大写。
- 按一次空格并稍等，which-key 会显示后续快捷键菜单。

| 基本操作 | 按键/命令 |
| --- | --- |
| 保存 | `:w` 回车 |
| 退出当前窗口 | `:q` 回车 |
| 保存并退出 | `:wq` 回车 |
| 放弃当前文件未保存修改并退出 | `:q!` 回车，谨慎使用 |
| 撤销 / 重做 | `u` / `Ctrl+r` |
| 复制一行 / 粘贴 | `yy` / `p` |
| 删除一行 | `dd` |
| 文件内搜索 | `/关键词` 回车；`n` 下一个、`N` 上一个 |
| 注释/取消注释一行 | `gcc` |
| 注释选中的多行 | 可视模式选中后按 `gc` |

注释操作由 Neovim 内置功能配合 ts-comments 提供；无需另装 Comment.nvim。

## 3. 都装了什么插件

下表列出锁文件全部 35 个条目。clangd、GDB、clang-format、lazygit 是外部程序，不计入插件数。

| 插件 | 在本环境中的功能 |
| --- | --- |
| LazyVim | 整合编辑器默认设置、插件配置和快捷键 |
| lazy.nvim | 插件管理、延迟加载、版本锁定；`:Lazy` 查看状态 |
| snacks.nvim | 文件搜索、文本搜索、文件浏览、通知、终端与 Lazygit 入口等 |
| which-key.nvim | 显示快捷键前缀菜单，帮助记忆按键 |
| nvim-lspconfig | 配置语言服务器，C/C++ 使用系统 clangd |
| clangd_extensions.nvim | clangd 扩展，例如源文件/头文件切换及 AST 等能力 |
| blink.cmp | 插入模式补全，来源包括 LSP、路径、片段和缓冲区 |
| friendly-snippets | 常用代码片段资源 |
| conform.nvim | 格式化；C/C++ 配置为 clang-format |
| nvim-lint | 外部 lint 集成框架；不代表已安装所有语言的检查器 |
| nvim-treesitter | 语法解析、高亮等；使用预打包解析器 |
| nvim-treesitter-textobjects | 基于语法结构的文本对象能力 |
| nvim-ts-autotag | HTML/相关文件标签辅助；不是 C++ 核心功能 |
| ts-comments.nvim | 按语言上下文辅助注释 |
| mini.ai | 扩展文本对象选择，例如括号、参数等 |
| mini.pairs | 自动配对括号、引号 |
| flash.nvim | 屏幕内快速定位；普通模式 `s` 开始，输入搜索内容后选标签 |
| grug-far.nvim | 跨文件搜索替换，入口 `Space s r` |
| gitsigns.nvim | 行号旁 Git 改动标记，hunk 预览、暂存、回退和 blame |
| trouble.nvim | 集中显示诊断、符号、引用、quickfix 等列表 |
| todo-comments.nvim | 高亮并查找 TODO、FIXME 等标记 |
| nvim-dap | DAP 调试客户端，本包连接 GDB DAP |
| nvim-dap-ui | 调试侧栏：变量、监视表达式、栈、断点、REPL 等 |
| nvim-dap-virtual-text | 将调试变量值显示在源码旁 |
| nvim-nio | DAP UI 使用的异步基础库，无需单独操作 |
| bufferline.nvim | 顶部缓冲区列表 |
| lualine.nvim | 底部状态栏，显示模式、文件、Git 等状态 |
| noice.nvim | 改善命令行、消息及部分弹窗显示 |
| nui.nvim | UI 基础库，无需单独操作 |
| mini.icons | 文件类型等图标 |
| tokyonight.nvim | 配色主题 |
| catppuccin | 另一套可选配色主题 |
| persistence.nvim | 编辑会话保存和恢复；不等同于 tmux 后台进程保持 |
| lazydev.nvim | 编辑 Neovim Lua 配置时的开发辅助；本包禁用了 lua_ls，不能视为完整 Lua LSP 环境 |
| plenary.nvim | 通用 Lua 基础库，例如供调试配置读取使用 |

**离线适配：** Mason、mason-lspconfig、mason-nvim-dap 被禁用；clangd 和 GDB 使用打包好的外部工具。Blink 使用 Lua 模糊匹配，避免现场下载原生库。Treesitter 不自动下载安装解析器，预置 C、C++、Lua、Vim、Vimdoc、Query、Bash、JSON、Markdown、Markdown inline。

本包没有把 dsh.nvim、Copilot 等 AI 补全插件装进 Neovim；DeepSeek Harness 独立运行。文件搜索使用 Snacks，不按 Telescope 教程操作。终端以 tmux 为主，Neovim 内可使用 Snacks 终端，没有强制引入 toggleterm。

## 4. 文件、搜索和窗口管理

以下均在普通模式使用。

| 按键 | 功能 |
| --- | --- |
| `Space e` / `Space f e` | 打开项目根目录文件浏览器 |
| `Space E` / `Space f E` | 浏览当前工作目录 |
| `Space Space` / `Space f f` | 按文件名搜索项目文件 |
| `Space f F` | 按文件名搜索当前工作目录 |
| `Space /` / `Space s g` | 项目全文搜索 |
| `Space s G` | 当前工作目录全文搜索 |
| `Space s w` | 搜索光标下单词；也可先选中文字再执行 |
| `Space ,` | 列出已打开的缓冲区 |
| `Space f r` | 最近打开的文件 |
| `Space s r` | 搜索替换界面；确认路径与匹配结果后再执行替换 |
| `Space s t` | 搜索 TODO 等标记 |
| `Space s k` | 查询快捷键 |
| `Shift+h` / `Shift+l` | 上一个 / 下一个缓冲区 |
| `Space b d` | 关闭当前缓冲区 |
| `Space -` | 上下分割编辑窗口 |
| `Space \|` | 左右分割编辑窗口，按空格后输入竖线字符 |
| `Ctrl+h/j/k/l` | 切换到左/下/上/右编辑窗口 |
| `Space w d` | 关闭当前编辑窗口 |

搜索框内输入关键词，用方向键选择，回车打开，`Esc` 退出。文件浏览器中选择目录并回车展开，选择文件并回车打开。路径过滤可能排除隐藏文件和 Git 忽略项；找不到构建产物时，可直接 `:e build/compile_commands.json`。

LazyVim 会推断项目根目录，未必等于 `pwd`。搜索范围不正确时使用大写结尾的 cwd 快捷键，或先在 Shell `cd` 到目标项目再启动 Neovim。

## 5. C/C++ 补全、跳转、诊断和格式化

先生成编译数据库，否则 clangd 可能无法正确找到头文件、宏定义与编译选项。在项目目录运行：

```bash
cmake -S . -B build -G Ninja \
  -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
cmake --build build
ctest --test-dir build --output-on-failure
test -s build/compile_commands.json && echo 'compile_commands.json 已生成'
```

示例项目的 `.clangd` 已指向 `build`。自己的项目可在现有 `.clangd` 中合并以下配置，勿直接覆盖已有配置：

```yaml
CompileFlags:
  CompilationDatabase: build
```

### 5.1 语言功能（普通模式）

| 按键 | 功能 |
| --- | --- |
| `gd` | 跳到定义，多目标时显示选择列表 |
| `gD` | 跳到声明 |
| `gr` | 查找引用 |
| `gI` | 查找实现，取决于语言服务器支持 |
| `gy` | 跳到类型定义 |
| `Ctrl+o` / `Ctrl+i` | 跳转历史后退 / 前进 |
| `K` | 显示类型、函数等悬浮信息 |
| `gK` | 显示函数签名帮助 |
| `Space c r` | 按符号语义重命名，不是简单文本替换 |
| `Space c a` | 可用代码操作/修复建议 |
| `Space c f` | 格式化当前文件；也支持可视选区 |
| `Space u f` | 切换全局自动格式化 |
| `Space u F` | 切换当前缓冲区自动格式化 |
| `Space c d` | 查看当前行详细诊断 |
| `]d` / `[d` | 下一个 / 上一个诊断 |
| `Space x x` | Trouble 诊断列表 |
| `Space x X` | 当前文件诊断列表 |
| `Space s s` | 当前文档符号列表 |
| `Space c l` | 查看 LSP 配置/状态入口 |

保存时可能自动格式化；想控制改动范围，可先关闭自动格式化，仅在需要时 `Space c f`。源文件和头文件切换也可使用 `:ClangdSwitchSourceHeader`。

### 5.2 补全（插入模式）

| 按键 | 功能 |
| --- | --- |
| 输入标识符、`.`、`->` | 按上下文自动触发补全 |
| `Ctrl+Space` | 手动打开补全/切换补全文档 |
| `Ctrl+n` / `Ctrl+p` | 下一个 / 上一个候选 |
| 方向键下 / 上 | 选择候选 |
| `Enter` | 接受已选择候选；没有可接受候选时正常换行 |
| `Ctrl+y` | 选择并接受候选 |
| `Ctrl+e` | 取消补全 |
| `Tab` / `Shift+Tab` | 代码片段占位符前进 / 后退；不是通用 Tab 接受补全 |
| `Ctrl+b` / `Ctrl+f` | 滚动补全文档 |

若 `Ctrl+Space` 被输入法截获，可用自动补全和 `Ctrl+n`、`Ctrl+y`。C++ 诊断主要来自 clangd，并不是必须另外启动 nvim-lint。

## 6. GDB 源码调试

本镜像配置的是 **GDB DAP**，不是 CodeLLDB。先使用 Debug 构建，并打开 C/C++ 源文件，确保已经保存且重新编译。

### 6.1 启动与附加

按 `F5`，选择 `GDB launch`：

1. `Executable`：可执行文件完整路径，默认是当前目录的 `build/cpp-demo`。
2. `Working directory`：程序工作目录，默认当前目录。
3. 参数输入使用 **JSON 数组**：无参数填 `[]`，示例 `['--wait']` 不是合法 JSON，应填 `["--wait"]`。
4. 配置会在 main 开始处停住，之后再次 `F5` 继续到断点或结束。

提示出现的顺序可能随 DAP 参数解析变化，以提示名称为准。自有程序路径必须改成实际构建产物。

`GDB attach` 会要求选择进程，并填写程序与工作目录。只能选择容器内可见且有权调试的进程。Linux ptrace 和 Docker 限制可能导致附加失败；不能把 launch 成功等同于任意 attach 成功，不建议为此直接开启 privileged。

### 6.2 调试快捷键（普通模式）

| 快捷键 | 等价入口 | 功能 |
| --- | --- | --- |
| `F5` | `Space d c` | 启动 / 继续 |
| `F9` | `Space d b` | 当前行切换断点 |
| `F10` | `Space d O`（大写 O） | 单步跳过函数 |
| `F11` | `Space d i` | 单步进入函数 |
| `Shift+F11` | `Space d o`（小写 o） | 跳出函数 |
| `Space d B` | — | 设置条件断点，例如 `answer == 42` |
| `Space d C` | — | 运行到光标位置 |
| `Space d u` | — | 显示 / 隐藏调试 UI |
| `Space d e` | — | 求值光标下表达式；也支持可视选区 |
| `Space d w` | — | 调试悬浮信息 |
| `Space d j` / `Space d k` | — | 切换调用栈帧 |
| `Space d r` | — | 打开 / 关闭调试 REPL |
| `Space d P` | — | 暂停 |
| `Space d t` | — | 终止调试 |
| `Space d l` | — | 使用上次配置再次运行 |

笔记本可能需要 Fn 配合功能键；终端不传递 Shift+F11 时，用 `Space d o`。`Space d a` 是 LazyVim 的“携带参数运行”入口，其参数框按 Shell 风格拆分；首次使用建议通过 F5，遵循本包 launch 的 JSON 参数输入。

### 6.3 变量、监视、调用栈、多线程

调试启动后 UI 自动打开，结束时自动关闭；可用 `Space d u` 手动切换。

- **Scopes**：当前栈帧的局部变量；移动到变量后回车展开结构体、数组等。
- **Watches**：进入监视面板，在条目/空行上按 `e` 编辑或添加表达式，例如 `answer`；`d` 删除监视项。
- **Stacks**：查看线程及栈帧，回车展开或选择相应项。切换栈帧后 Scopes 随之变化。
- **Breakpoints**：集中查看断点；`t` 切换断点状态，`d` 删除对应项。
- **REPL**：交互求值；具体命令由适配器支持情况决定，并非所有 GDB CLI 命令都可直接输入。

面板局部映射与源码窗口不同。UI 默认动作包括回车展开、`e` 编辑、`d` 删除、`o` 打开、`t` 切换；只对支持对应动作的元素有效。

多线程示例可在 `checked_add` 内部设置断点，运行后在 Stacks 查看工作线程及调用栈。变量尚未初始化、超出作用域或被优化掉时，无法求值是正常情况。

## 7. Git：查看修改、暂存和提交

需在 Git 仓库里打开文件。行号旁的增加/修改/删除标记来自 gitsigns，不是编译错误。

| 普通模式快捷键 | 功能 |
| --- | --- |
| `]h` / `[h` | 下一个 / 上一个 Git 改动块 |
| `Space g h p` | 行内预览改动块 |
| `Space g h s` | 暂存当前改动块；可用于可视选区 |
| `Space g h u` | 撤销暂存改动块 |
| `Space g h S` | 暂存当前整个文件 |
| `Space g h r` | 回退当前改动块，会丢弃相应修改 |
| `Space g h R` | 回退当前文件，会丢弃相应修改 |
| `Space g h d` | 查看文件差异 |
| `Space g h b` | 查看当前行 blame |
| `Space g g` | 在项目 Git 根目录打开 Lazygit |
| `Space g G` | 在当前目录打开 Lazygit |
| `Space g s` | Git 状态选择器 |

Lazygit 是独立 TUI 程序，也可在 Shell 输入 `lazygit`。进入后使用 `?` 查看所在面板的快捷键，方向键选择条目，在文件面板按空格暂存/取消暂存，`c` 进入提交，`q` 退出。提交前检查 diff；提交身份按项目需要设置，不必修改全局 Git 配置。离线环境可以本地提交，push/pull 需要可达的 Git 服务。

## 8. tmux 配合编译、测试和 Harness

在容器内进入项目目录后运行：

```bash
bash ~/.local/share/cpp-dev/scripts/start-dev-session.sh "$PWD"
```

会话名称为 `cpp-dev`，使用专用 socket `cpp-dev`。窗口包括 `edit`、`build`、`git`、`agent`；编译、测试放在 build 的 Shell 中执行。

| tmux 按键 | 功能 |
| --- | --- |
| `Ctrl+b`，松开，再 `n` / `p` | 下一个 / 上一个窗口 |
| `Ctrl+b`，再 `w` | 选择窗口 |
| `Ctrl+b`，再 `\|` | 左右分屏 |
| `Ctrl+b`，再 `-` | 上下分屏 |
| `Ctrl+b`，再方向键 | 切换面板 |
| `Ctrl+b`，再 `d` | detach，程序在运行中的容器里继续执行 |

重连：

```bash
# Ubuntu 宿主机上
sudo docker compose exec dev bash
# 进入容器后
source ~/.local/share/cpp-dev/env.sh
tmux -L cpp-dev attach -t cpp-dev
```

Neovim 的 `Ctrl+h/j/k/l` 切换编辑器窗口，不会自动穿透到 tmux。SSH 断开后只要容器仍运行，tmux 会话就可重新连接；容器停止或重建不会保留运行中的 tmux 进程。

Harness 是 Compose 中独立的 `harness` 服务，通过虚拟机 `8080` 端口访问，仍需服务自己的认证信息。它不占用 Neovim 快捷键；不启动 Harness 也能正常编辑、编译和调试。agent 窗口可用作操作终端，无需再重复启动一个占用同端口的服务。

## 9. 从零练习一次 C++ 开发闭环

在容器内执行；若 `/workspace/demo` 已存在，请直接使用或换一个新目录，不要重复覆盖：

```bash
source ~/.local/share/cpp-dev/env.sh
test ! -e /workspace/demo && cp -r /opt/dev-env-setup/examples/cpp-demo /workspace/demo
cd /workspace/demo
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
cmake --build build
ctest --test-dir build --output-on-failure
./build/cpp-demo
nvim src/main.cpp
```

预期构建成功、CTest 通过，运行程序输出 `answer=42`。

1. 将光标移动到 `checked_add`，按 `gd` 跳转定义，`Ctrl+o` 返回。
2. 按 `gr` 查看引用，`K` 查看签名；按 `Space /` 搜索 `checked_add`。
3. 按 `i` 编辑，观察补全；输入一个临时语法错误，`Esc` 后用 `Space c d` 查看诊断，再撤销错误。
4. 保存后在另一 Shell 重新构建，回到 Neovim 在有效源码行按 F9。
5. F5 选择 GDB launch，确认程序路径、工作目录和 `[]` 参数。停在 main 后继续到目标断点。
6. F10/F11 单步，查看 Scopes 和 Stacks，使用 `Space d e` 求值，最后 `Space d t` 结束。
7. 若项目已经由你纳入 Git 管理，可修改一行并保存，用 `Space g h p` 查看 diff，再决定是否暂存和提交。

这组步骤是用户操作练习与预期结果，不表示本次逐键执行了所有交互验收。

## 10. 离线维护、备份与故障排查

### 10.1 不要在离线机器上滚动更新

可以用 `:Lazy` 查看插件，但不要随意执行 Update、Sync、Clean 或安装新的 Extra。锁文件只记录版本，不能代替实际插件文件。新增插件、解析器或外部工具应在可联网的构建环境准备后重新打包。

`Space u C` 可选择已安装主题。图标显示方块时，在**运行 SSH 客户端的电脑终端**设置支持 Nerd Font 的字体；仅把字体放进无桌面的 Docker 容器通常无效。

### 10.2 保存你的配置修改

当前 Compose 只挂载项目目录，没有挂载 Neovim 配置。容器重启通常保留配置修改，删除并重建容器则会丢失修改。

修改前，在 Ubuntu 宿主机交付目录运行：

```bash
backup_dir="nvim-config-backup-$(date +%Y%m%d-%H%M%S)"
sudo docker compose cp dev:/home/dev/.config/cpp-dev-nvim "./$backup_dir"
```

确认备份后，可编辑容器内 `lua/config/keymaps.lua` 或 `lua/plugins/*.lua`。长期使用应将完整配置副本纳入自己的版本管理，并明确挂载配置目录或重新构建镜像。不要直接用空目录挂载 `/home/dev`，会遮住已安装工具和插件。

### 10.3 常见问题

| 现象 | 检查方法 |
| --- | --- |
| 打开的是空白原生 Neovim | 容器内检查 `echo "$NVIM_APPNAME"`，应为 `cpp-dev-nvim`；先 source 环境脚本，勿用 sudo nvim |
| 头文件找不到、跳转失效 | 检查 `build/compile_commands.json`、`.clangd`、源码路径与实际编译选项；用 `Space c l` 查看语言服务 |
| clangd 未启动 | Shell 检查 `command -v clangd`；Neovim 执行 `:checkhealth vim.lsp` |
| 格式化失败 | Shell 检查 `clang-format --version`；编辑器执行 `:ConformInfo` |
| F5 无调试配置 | 先打开 `.c`/`.cpp` 文件；检查 `:set filetype?`，应为 c/cpp |
| 断点不命中 | 确认 Debug 构建、已保存并重新编译、调试程序路径正确；检查是否停在可执行语句上 |
| 附加进程被拒绝 | 检查同用户/同容器可见性及 ptrace 策略；先验证 launch，不默认放开所有容器权限 |
| 改动没有 Git 标记 | 文件必须位于 Git 工作树；检查 `git status` 和 `:Gitsigns debug_messages` |
| 查不到快捷键或有冲突 | `Space s k` 搜索；`:verbose nmap <F5>` 或 `:verbose nmap <Space>cf` 查看定义来源 |
| 插件提示下载失败 | 不要在目标离线机更新；核对是否误用了另一套配置/数据目录 |
| 查看完整消息 | `:messages` 或 `Space n` |

### 10.4 核对依据与验证范围

本手册核对了镜像内 `lua/config/lazy.lua`、`lua/plugins/debug.lua`、离线配置和锁文件，以及固定版本 LazyVim 的 `config/keymaps.lua`、LSP、Snacks、Blink、Gitsigns、DAP Extra 与 DAP UI 配置源码。完整插件 commit 以镜像内 `lazy-lock.json` 为准。

既有自动验证记录在本交付目录 `verification.log`、`verification-details/` 和 `修复与验收.md`。本次工作为读取镜像、核对配置和编写手册，没有重新进行所有终端按键、SSH 断线、目标虚拟机 attach 或真实模型调用验收。快捷键实际能否生效仍取决于终端传键、文件类型、语言服务器和调试会话状态。
