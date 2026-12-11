# Ubuntu 22.04 离线安装

适用于 Ubuntu 22.04 LTS（Jammy）64 位 x86。目标机运行 `uname -m` 应显示 `x86_64`。包内附带便携版 CPython 3.10 和 pip，并提供完整的 Linux wheels。安装只使用 Ubuntu 基础系统自带的 Bash、tar、gzip 和 coreutils，不需要系统 Python、APT、编译工具、网络或 sudo。转换不需要 Pandoc、LaTeX 或 Office。

## 安装与转换

将 `md-to-word-drawio-ubuntu22.04-amd64.tar.gz` 复制到目标机器上有写权限的目录，执行以下命令：

```bash
tar -xzf md-to-word-drawio-ubuntu22.04-amd64.tar.gz
cd md-to-word
bash install-offline.sh
bash md2word.sh "/路径/输入.md" -o "/路径/输出.docx"
```

也可以复制整个未安装的 `md-to-word` 目录。工作目录需要允许执行程序。安装过程会校验运行时和全部 wheel 的 SHA-256，并在技能目录下创建 `.runtime`。可以从任意目录用绝对路径调用 `md2word.sh`。若使用 Codex 的技能发现功能，可把整个目录放在当前环境的技能目录下，或者将其放在已配置的技能位置。

## draw.io 图源与独立图片

以普通用户执行。安装包自带 draw.io Desktop 32.8.0、Poppler、字体与运行库，解压在技能目录的 `.drawio`。使用 Chromium 无桌面模式和 Linux 用户命名空间，无需显示器、X Server 或 Word 插件。受限容器需能创建用户命名空间。建议将新版解压到空目录，再执行安装。

```markdown
![整体流程](figures/流程.drawio)
![流程第二页](figures/流程.drawio#page=2)
```

```bash
bash md2word.sh "说明.md" -o "说明.docx"
bash md2word.sh "说明.md" --drawio-format png -o "说明-位图.docx"
bash md2word.sh "figures/流程.drawio" --page 2 -o "流程-第二页.svg"
bash md2word.sh "figures/流程.drawio" -o "流程.png"
```

脚本用 draw.io 在本地导出裁切后的指定页，再由 Poppler 生成 SVG 和 288 DPI 的 PNG。默认在 DOCX 中嵌入 SVG 和 PNG 预览。SVG 中的文字以字形轮廓显示，图内修改请编辑源文件。源图中的位图保持原有清晰度。为确保离线输出完整，请在图源内嵌入引用的外部图片。图中涉及专用字体、公式或复杂标签时，在目标 Word 中核对一次。

## 自检

```bash
.runtime/bin/python3.10 --version
.runtime/bin/python3.10 -I scripts/self_test.py
```

自检验证中文内容、可编辑公式、矩阵、表格、图片、编号及错误行为。查看最终排版需要 Word 或兼容软件。正文默认请求宋体，可用 `--font "Noto Sans CJK SC"` 指定查看端已有的字体。字体由查看端提供，图内文字使用包内文泉驿正黑和 Liberation 字体。

## 转换范围

支持常见 Markdown 标题、段落、列表、链接、代码、表格、PNG/JPEG 等本地图片及常见 LaTeX 公式。公式使用 `$...$` 和 `$$...$$`。复杂 LaTeX、自定义宏、脚注、HTML、Obsidian 专用语法和 Mermaid 等可能需要先整理。远程图片须先保存为本地文件，再把图片引用改为本地路径。复制 Markdown 时保留所引用图片的相对位置。

默认拒绝覆盖已有输出。有转换警告时默认停止。可用 `--allow-warnings` 输出含部分转换内容的 DOCX，并查看同名 `.conversion.json`。长公式和宽表格建议在查看端核对。

运行时来自 [Astral Python Build Standalone 20261001](https://github.com/astral-sh/python-build-standalone/releases/tag/20261001)，wheel 来自 [PyPI](https://pypi.org/)。分发的软件包内附各自的许可文件。
