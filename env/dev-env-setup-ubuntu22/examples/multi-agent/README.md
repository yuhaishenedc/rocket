# 多智能体实施与验收说明

**状态：本地 worktree 与构建门禁已实测；真实模型 Agent/Workflow/Teams 未验收。**
没有模型凭据，没有模拟模型输出，没有把普通脚本任务称为真实子智能体。
`limits.json` 是本工程的运行约束清单，不是官方 Harness 配置；当前预算 0，模型任务默认禁用。
尚无已接入计费的执行器，因此不能声称已实现费用硬限制、单 Agent 超时和失败重试监督。

官方依据：本包保存的 Harness 源码归档提交见 `docs/sources.json`，以及已安装 CLI 的 --help。
参考官方 `docs/tool-catalog.md`、`packages/workflow/workflow-ptc/README.md`、
`packages/subagent/tool-subagent/README.md`、`packages/team/agent-team/README.md`。
源码 master 文档可能比 npm RC 更前；包内实际配置/CLI 优先，UI 对应功能仍需真人复验。

官方区别：

1. `dsh web` 是入口；没有自造 `dsh workflow run` 命令。
2. Workflow 工具接受 `meta`、JS body `script` 和可选 `args`；body 可用 `agent()`、`parallel()`、`pipeline()`。
   `readonly-workflow.js` 仅使用已核对的工具签名，必须在 read-only 会话运行。
3. Workflow 配置有 `maxConcurrentAgents` 和 `maxTotalAgents`，但没有总耗时上限；`syncTimeoutMs` 仅限制初始同步 JS。
   Web preset 的引擎位于 preset 插件树，不能用一个猜测的顶层 YAML 项假装覆盖它。
4. Agent Teams 是可选共享任务板，默认关闭。当前文档在根会话模型菜单提供 Use Agent Teams。
   它不会建立 worktree，也不会跨进程协调；只能用于只读或已保证无并行写冲突的场景。
5. 当前 subagent 文档提供可选 cwd；Workflow agent() 文档没有独立 cwd 字段，不能擅自编造。
   写入型任务采用各 worktree 内独立 Harness 会话/进程，不复用共享 checkout 的 Teams 写任务。

## 可运行的隔离和门禁

先将 cpp-demo 复制到专用测试目录，初始化 Git 并使用你自己的提交身份做首个提交。仓库必须干净。

```bash
python3 scripts/worktree-task.py prepare /absolute/path/cpp-demo --run trial-01
# 在同级 cpp-demo-agent-runs/trial-01/{implementer,tester} 创建独立分支及工作树。
# 人工批准任务后，分别在这些路径内启动 Harness；两者各自使用 build/。
DSH_PERMISSION_MODE=workspace-write bash scripts/start-harness.sh /absolute/path/cpp-demo-agent-runs/trial-01/implementer
# 审查新增文件后，由人工 git add；门禁拒绝未审查的 untracked 文件。
python3 scripts/worktree-task.py gate /absolute/path/cpp-demo --run trial-01 --task implementer --timeout 300
```

gate 运行 CMake configure、`cmake --build build`、`ctest --test-dir build --output-on-failure`，
保存命令日志、二进制完整 diff 和哈希。运行前后 diff 必须一致；否则重新门禁。
脚本不 merge、不 push、不删除 worktree，不自动提交。它只验证工程门禁，不执行模型。

## 六个角色的操作提示词

Planner：读取需求和只读报告，提出有依赖关系的任务、允许修改的文件、测试计划及费用估计；等人工批准写入。

Analyzer（read-only）：分析结构、复杂度和性能瓶颈，给出文件行号与证据，不修改文件。

Reviewer（read-only）：审查溢出、异常、生命周期、竞争条件和边界；不暂存、不修复、不执行危险命令。

Implementer（独立 worktree）：只执行已批准任务，记录提示词、改动文件、运行命令与结果；不得改主工作树或 push。

Tester（独立 worktree）：在已批准的 Implementer 提交上创建新的测试分支或由人工 cherry-pick 该提交后再测试；
不要在仍指向旧 base 的 tester 分支上测试后声称覆盖了实现。设计边界测试，失败则返回证据。

Integrator：人工查看两个只读报告和每个 diff，确认测试对应精确提交；停止写入任务后再审查。
检查 base 未漂移、工作树干净、最终提交与门禁内容一致；在临时集成分支重新构建/测试。
**得到明确人工批准后才由人工合并。** 合并产生新差异时必须重新测试，之后再次决定是否推送。

## 待完成的真实验收

配置受控模型凭据与外部费用硬限额，验证权限拒绝行为；安装/核对当前 profile 的并发限制。
先执行两名只读 Agent 的并行分析并保存真实会话 ID、提示词、汇总、token/费用和失败原因；
再执行单名 Implementer 的 worktree 修改及 Tester 验证，记录 diff、人审结论。
最后按需验收 Teams；任何实验性或版本不支持的功能标注限制，不得改用模拟结果顶替。
