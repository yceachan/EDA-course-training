---
title: EDA 前端基础与工程基本素养导读
tags: [EDA, ASIC, STA, Low-Power, Verification, Index]
note_types: document
created: 2026-12-26
updated: 2026-12-26

---

# EDA 前端基础与工程基本素养导读

**Abstract**　本目录沉淀本课程十项实验（尤其是 I²C 含 IO 顶层与 MAC16 1 GHz 低功耗收敛）迭代过程中反复暴露的共性认知盲区与数字 IC 前端工程基本素养。全部内容以实测工艺库（ICsprout55 55 nm 9T SVT/LVT 与 3.3 V GPIO）、OpenSTA 签核报告和门级 VCD 功耗数据为锚点，按“电气边界 → 多角时序与微架构 → 低功耗与 PPA 权衡 → RTL 编码、验证与工具链视图”四条主轴组织，并与仓库已有的[从 FPGA 到 ASIC 的静态时序分析](../asic-timing.md)和[串行 MAC16 赛题工程难度分析](../serial-MAC16-Analysis.md)形成互补。

## 知识地图

| 编号 | 文档 | 核心主题 | 对应工程实例 |
| :---: | --- | --- | --- |
| 01 | [时钟周期、边沿转换时间与芯片边界约束](01-timing-slew-and-io-boundary.md) | 区分时钟周期、总线速率、GPIO 翻转频率与单次边沿 Slew；理解阈值降额、核内与 IO 分区约束、开漏上拉物理模型 | `lab08` I²C 从机 50 MHz、20 pF 负载、1 ns 核内限制与 8 ns GPIO 库限 |
| 02 | [多工艺角 STA、单周期收敛与时序例外边界](02-sta-corners-and-architecture-closure.md) | PVT 三工艺角与建立/保持/恢复/移除；MCP 的硬件前提与禁用例外时的流水重构；控制与数据解耦、高扇出缓冲与后端边界 | `lab09` CPU 2048 DFF 高扇出风暴、`lab10` MAC16 无例外 1 GHz 收敛 |
| 03 | [数字 IC 低功耗设计与 PPA 联合权衡](03-low-power-and-ppa-tradeoffs.md) | 动态功耗 $\alpha C V^2 f$ 与单拍能耗；ICG 门控原理与成本；结构性节电、多阈值混用、数据相关门控拐点与反 Reward Hacking | `lab10` 从 4.28 mW 降至 1.95 mW（及 618 µW MCP、1.78 mW 零前缀、分段停钟对照） |
| 04 | [数字 IC 前端工程基本素养：可综合 RTL、独立验证与工具链视图](04-rtl-verification-and-eda-literacy.md) | 可综合编码、复位与 CDC 纪律；独立 Golden、四态比对、覆盖率、故障注入与门级复验；EDA 标准文件视图与报告审阅清单 | `lab01`～`lab10` 全流程避坑（`lab07` 高阻假通过、`lab03` NACK 注入等） |

## 与仓库既有专题的分工

- [从 FPGA 到 ASIC 的静态时序分析](../asic-timing.md)：偏重标准单元 NLDM 查表、时序图建模和 CPU 缓冲树的底层原理解剖。
- [串行 MAC16 赛题工程难度与 55 nm 高频收敛分析](../serial-MAC16-Analysis.md)：聚焦集创赛规则、评分结构、55 nm 物理缩放与开源/商业工具链边界。
- **本目录（`docs/EDA-basic/`）**：聚焦从课程实验迈向数字 IC 工程实践时最容易混淆的基础概念纠偏、定量直觉建立与日常签核/验证素养。

> [!note]
> **Ref:** [仓库公共工作流](../frontend-workflow.md) | [十题设计分享](../courses-design/README.md) | [Issue 001 验收记录](../../.issues/closed/001-feat-course-labs/todo.md)
