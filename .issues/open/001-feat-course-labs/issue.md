# 001 · feat/course-labs：十项数字 IC 前端实验落地

- **状态**：Open（对应分支 `feat/course-labs`，基线 `a69112c`）
- **实时进度与构建证据**：统一维护于同目录 [todo.md](todo.md)

## 背景与目标

基于 `a69112c` 整理的[十份课程任务书](../../../README.md#trails)，在 Fedora 开源与个人友好工具链上完成十项数字 IC 前端实验的代码实现、仿真验证与逻辑综合，交付可复现的公开仓库工程与技术文档。

## 范围与验收标准（Scope & Acceptance）

- **In Scope**：
  - `01～03`（Vivado FPGA）：完成独立自检、BD/顶层综合与 XSim 仿真（02 领航者 7010、03 米联客 MZ702P）。
  - `04～07`（RTL + 综合）：保留《timer等参考.docx》分模块验证平台（参考 RTL 作 Golden，见 [reference-rtl-2026-12-25.md](../../../.agents/memories/reference-rtl-2026-12-25.md)），并完成 ICsprout55 55 nm 逻辑综合与最大延迟预算检查。
  - `08～09`（ASIC 综合 + 三角 STA + 门级复验）：基于 ICsprout55 55 nm 完成覆盖率、TT/SS/FF 三角签核与零延迟门级回归；08 唯一目标为带 20 pF 外部 SDA 的含 IO 顶层（50 MHz），09 沿用配套 CPU（100 MHz）。
  - `10`（核心课题 `mac16`）：基于 ICsprout55 55 nm，采用 drain 切换语义收齐六组（见 [10-mac16.md](../../../docs/courses/10-mac16.md#切换时刻的规格冲突)），不使用 `set_multicycle_path`/`set_false_path`/`set_disable_timing`，完成 **1 GHz 三角（TT/SS/FF）收敛**与 6/6 纯黑盒门级复验（门级 VCD 功耗实测留档）。
  - 工程与文档规范：公共流程收束至 [frontend-workflow.md](../../../docs/frontend-workflow.md)，公开仓库无断链、无课程受限原件泄露。
- **Out of Scope（不纳入本 Issue 关单条件）**：
  - 物理后端实现（ICC2 / 布局布线 / LVS / SPEF 寄生提取）。
  - `lab02` / `lab03` 实物开发板上板下载（留待独立硬件验证 Issue）。
  - `lab10` 的 300 µW / 100 µW 功耗硬门限（后续如需单独攻关低功耗，新开独立 Issue）。
  - `lab07` 课程原题与参考 RTL 的历史语义分歧（待课程方确认）。

## 关单前剩余阻塞项（Exit Criteria）

1. **`lab10`**：解耦前端控制与乘加路径，消除 SS 角 1 GHz 建立违例，实现 TT/SS/FF 三角全过且门级 6/6 通过。
2. **`lab08`**：明确 20 pF 外部 SDA 在 ICsprout55 GPIO 阈值下的 `max_slew` 签核口径并闭环。

> 本 Issue 只定义 `feat/course-labs` 的目标、边界与关单条件；逐题日常进度、实测数值与下一步行动均更新在同目录 [todo.md](todo.md)，不再向本文件追加过程备忘录。
