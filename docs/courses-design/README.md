---
title: EDA 技术课程十题开源设计分享总览
tags: [EDA, FPGA, ASIC, RTL, Open-Source, ICsprout55]
note_types: document
created: 2026-12-26
updated: 2026-12-26

---

# EDA 技术课程十题开源设计分享总览

**Abstract**　本目录面向开源社区与数字 IC 前端学习者，按“FPGA 视频链路 → 经典 RTL 与双轨验证 → 55 nm ASIC 覆盖与三角收敛 → 1 GHz 低功耗串行 MAC16”四条主线，系统拆解《SWJTU-EDA技术》十项课程实验的硬件架构、设计取舍、验证方法与开源工具链（Fedora + Icarus Verilog / Verilator / Yosys + ABC / OpenSTA + ICsprout55 55 nm，FPGA 题使用 Vivado 2026.1）复现结果。与偏向任务书和复现指令的 [docs/courses/](../courses/) 不同，本目录重点阐释“电路为何这样设计”与“工具报告背后的物理根因”。

## 四阶段演进主线与全十题实测总览

十项实验覆盖数字前端从纯组合逻辑到 55 nm 1 GHz 低功耗签核的完整能力阶梯：

| 专题分享文档 | 涵盖实验 | 目标工艺 / 器件 | 主频 | 最终规模与核心实测指标 |
| --- | --- | --- | ---: | --- |
| [01 · FPGA 与 HDMI 视频链路](01-fpga-video-pipeline.md) | 01 译码器 / 02 彩带 / 03 ADV7611 | Zynq-7010 / Zynq-7020 | 50 / 74.22 / 371.09 MHz | `lab01` 4 LUT2；`lab02` 196 LUT + 8 OSERDESE2；`lab03` 182 笔 I²C 配置与 NACK 注入复现 |
| [02 · 经典 RTL 与双轨验证](02-rtl-modules-and-verification.md) | 04 TIMER / 05 序列检测 / 06 FIFO / 07 APB | ICsprout55 9T SVT | 20～50 MHz | 面积 185～1,580 µm²；完整暴露采样相位差、无效拍门控、满空并发读写、高阻假通过等经典验证坑 |
| [03 · 55 nm ASIC 覆盖与三角收敛](03-asic-i2c-and-two-stage-cpu.md) | 08 I²C 含 IO / 09 两级流水 CPU | ICsprout55 9T SVT + 3.3 V GPIO | 50 MHz / 100 MHz | `lab08` 18,306 µm²、20 pF 分区电气签核、门级 111/111；`lab09` 30,135 µm²、2048 DFF 分级缓冲、门级 24/24 |
| [04 · 55 nm 1 GHz 低功耗 MAC16](04-mac16-1ghz-low-power-design.md) | 10 串行 MAC16（集创赛原题） | ICsprout55 9T LVT | **1 GHz** | 6,090.12 µm²、433 DFF + 17 ICG、无例外三角 Setup +52.89 ps / Hold +21.01 ps、TT 功耗 **1.954 mW** |

## 阅读建议与延伸材料

- **先看工具环境与一键复现**：[仓库根目录 README](../../README.md#toolchains) 与 [数字前端实验公共工作流](../frontend-workflow.md)。
- **同步补齐底层概念**：阅读本目录第 03、04 篇时，建议配合 [EDA 基础与工程基本素养](../EDA-basic/README.md) 中的 Slew/IO 边界、多角 STA 与低功耗权衡三篇笔记。
- **查阅正式验收证据与原始约束**：[Issue 001 十题验收记录](../../.issues/closed/001-feat-course-labs/todo.md) 与 [单题静态任务书](../courses/10-mac16.md)。

> [!note]
> **Ref:** [仓库公开交付边界](../../README.md#standard) | [EDA 基础素养索引](../EDA-basic/README.md)
