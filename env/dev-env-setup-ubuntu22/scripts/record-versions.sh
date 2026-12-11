#!/usr/bin/env bash
set -euo pipefail
export PATH=/opt/cpp-dev/bin:/opt/cpp-dev/nvim/bin:/opt/cpp-dev/node/bin:$PATH
{
  echo 'Actual binary versions, collected 2026-11-14 Asia/Shanghai'
  for c in nvim git gdb g++ clang clangd cmake ninja node npm lazygit tree-sitter; do
    echo "--- $c ---"; "$c" --version | head -n 3
  done
  tmux -V
  /opt/cpp-dev/harness/node_modules/.bin/dsh --version
  git -C /root/.local/share/nvim/lazy/LazyVim describe --tags --exact-match
} > /bundle/docs/actual-versions.txt
shellcheck -S warning /bundle/install.sh /bundle/verify.sh /bundle/scripts/*.sh > /bundle/docs/logs/shellcheck.log
python3 - <<'PY'
import pathlib,json
root=pathlib.Path('/bundle')
sources=json.loads((root/'docs/sources.json').read_text())
lines=['# 官方项目活跃度与来源','', '查询日期：2026-11-14（Asia/Shanghai）。数值来自 GitHub REST API 原始响应，见 upstream/。','', '| 项目 | Star | Fork | 最近 push (UTC) | 最新 Release |', '|---|---:|---:|---|---|']
for s in sources:
    lines.append(f"| [{s['repository']}]({s['url']}) | {s.get('stargazers_count','未取得')} | {s.get('forks_count','未取得')} | {s.get('pushed_at','未取得')} | {s.get('release','未提供 GitHub Release')} |")
lines+=['','选型不只看 Star：Neovim/LazyVim、tmux、Lazygit 持续维护；DAP/UI 属于相对稳定接口，Release 较旧不代表没有提交。', 'LazyVim starter 是低频更新的配置模板，不当作独立运行引擎评估。Harness 高 Star 并不改变 Developer Preview 的兼容性及安全限制。', 'open_issues_count 包含 API 定义下的 Issue/PR 统计；没有把零 Issue 解释为零缺陷。', '没有扫描全部 Issue 个案，兼容性结论仅以本包实际编译、协议测试和离线部署测试为依据。']
(root/'docs/project-sources.md').write_text('\n'.join(lines)+'\n')
PY
