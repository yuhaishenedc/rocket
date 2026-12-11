---
name: md-to-word
description: 将 UTF-8 Markdown 转换为 Word DOCX，支持中文、可编辑数学公式、表格和本地图片。适用于离线 Ubuntu 22.04 x86_64，附带 Python 3.10 运行时和全部依赖。
---

# Markdown 转 Word 与 draw.io 离线导出

遇到本地 `.drawio` 图片引用时，直接执行转换。默认把矢量 SVG 和同图 PNG 预览嵌入 Word。用 `![图名](figures/图.drawio#page=2)` 选择第二页，默认选第一页。仅嵌入 PNG 可用 `--drawio-format png`。用户需要独立图像时，执行 `bash md2word.sh "图.drawio" -o "图.svg"` 或指定 `.png`，可加 `--page 2`。

首次使用时在技能目录执行 `bash install-offline.sh`。环境与复制方法见 [离线使用说明](OFFLINE.md)。

```bash
bash /技能目录/md2word.sh "输入.md" -o "输出.docx"
```

相对输入和输出路径以调用者当前目录为准。省略 `-o` 时，DOCX 和 `.conversion.json` 写在源文件旁。转换会保护已有输出，需要覆盖时显式传入 `--overwrite`。

保留源 Markdown。图片使用相对于源文件的本地路径。支持 `$...$` 和 `$$...$$`，公式写入可编辑的 Word OMML。遇到 Obsidian 双链、嵌入、callout 或其他无法完整转换的语法时，按需在临时副本中转换为标准 Markdown。保留副本相对图片的位置或同步调整图片路径。

有转换警告时默认停止。用户接受部分转换时可用 `--allow-warnings`，同时提供转换报告并说明受影响的内容。报告记录结构性结果，按用户需求在可用的 Word 或兼容软件中核对实际排版。
