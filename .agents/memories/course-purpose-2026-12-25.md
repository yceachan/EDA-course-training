# 课程目标与工程取舍（长期底线）

> **注意**：本记忆只记录长期不变的项目取舍底线；各题现行目标、放宽项、最新实测数据与下一步待办以当前 Issue 下的唯一进度板 [001/todo.md](../../.issues/open/001-feat-course-labs/todo.md) 为准。

## 核心定位

项目从 SWJTU《EDA 技术》课程实验出发，目标是在个人 Fedora 主机上用开源或个人友好工具链复现数字 IC 前端工程，并以开源技术笔记讲清设计取舍（见 [BG](../../README.md#bg)、[Standard](../../README.md#standard)、[Academic](../../README.md#academic)）。

## 不可推翻的长期决定

1. **上限边界**：课程沟通记录（本机 `materials/In-Practice/lab/README.md`）确认逻辑综合必做、ICC2 与上板可省，故项目整体止于逻辑综合与综合后 STA。
2. **四组题型分工**：
   - `01～03`：保持 Vivado FPGA 流程，不做 ASIC 改写（02 用领航者 7010 上板可选，03 用米联客 MZ702P 暂不上板）。
   - `04～07`：按单题规格与《timer等参考.docx》合并验收，保留独立参考比对与逻辑综合（参考 RTL 选用见 [reference-rtl-2026-12-25.md](reference-rtl-2026-12-25.md)）。
   - `08～09`：统一采用开源 55 nm ICsprout55 v2（08 唯一综合目标为 20 pF SDA 含 IO 顶层，09 使用与 Golden 配套的 `TWO_STAGE_CPU_TB.zip` 版本，详见 [09-cpu.md](../../docs/courses/09-cpu.md#工程版本)）；两题维持各自 50 MHz / 100 MHz 目标，不向 1 GHz 扩张。
   - `10`：采用开源 55 nm ICsprout55 v2，模式切换采取 drain 语义保留在途结果以收齐六组（见 [10-mac16.md](../../docs/courses/10-mac16.md#切换时刻的规格冲突)），禁用 `set_multicycle_path`/`set_false_path`/`set_disable_timing` 等时序例外。
3. **工具链原则**：OpenSTA 跟踪上游 master 按提交编译缓存（支持 VCD 窗口功耗），工艺库通过 `scripts/fetch-ics55.sh` 按 SHA-256 拉取；公共流程集中于 [frontend-workflow.md](../../docs/frontend-workflow.md)。
4. **开源边界**：公开部分只保留原创代码、任务书、重建脚本与技术分析；课程原件、提取的受限代码与个人报告留在本机 `.gitignore` 目录（见 [README Layout](../../README.md#layout)）。
