# 001 · 工作进度板（Work Progress）

> 配套需求与关单标准见 [issue.md](issue.md)。

> **单一真相源**：本文件是全仓库唯一维护“当前验收边界、各题最新实测状态与下一步待办”的入口。各题静态规格见 [docs/courses/](../../../README.md#trails)，公共流程见 [docs/frontend-workflow.md](../../../docs/frontend-workflow.md)，运行证据位于本机 `build/labXX/`。

## 现行全局边界

- **01～03（Vivado FPGA）**：保持原课程 Zynq-7000 Vivado 流程，不做 ASIC 改写（02 上板可选，03 暂不上板）。
- **04～07（RTL 验证 + 标准单元映射）**：按单题规格与《timer等参考.docx》保留独立 Golden/DUT/Monitor 比对，并执行 ICsprout55 55 nm 逻辑综合与最大延迟预算检查（见 `synth.log`、`budget.rpt`）。
- **08～09（ICsprout55 55 nm 综合、三角 STA 与门级复验）**：维持各自课程时钟目标（08 为 **50 MHz / 20 ns**，09 为 **100 MHz / 10 ns**），**不向 1 GHz 扩张**。
- **10（核心课题 `mac16`）**：在 ICsprout55 55 nm 下仅追 **1 GHz（1.0 ns）无时序例外（禁用 MCP/false_path）三角（TT/SS/FF）收敛** 与 6/6 黑盒门级复验；**放宽 300 µW 功耗硬门限**（门级 VCD 功耗持续实测留档）。

## 十题进度与证据

- [x] **lab01** [2–4 译码器](../../../docs/courses/01-decoder.md) — 四码自检、Vivado 模块综合与原理图分析（`lab01/sim.log`、`utilization.rpt`、`synth.dcp`）
- [x] **lab02** [领航者 HDMI 彩带](../../../docs/courses/02-color-bar.md) — 像素核整帧自检、领航者 7010 双时钟 BD 与综合（`lab02/sim.log`、`clocks.rpt`、`board.dcp`；上板可选）
- [x] **lab03** [米联客 ADV7611 I/O](../../../docs/courses/03-adv7611.md) — MZ702P BD、182 笔 ACK/NACK 与缩小视频帧 XSim 及顶层综合（`lab03/link.log`、`nack.log`、`board.dcp`）
- [x] **lab04** [分秒定时器](../../../docs/courses/04-timer.md#本机复现) — 保留原采样失配与对齐复跑、单拍规格检查、ICsprout55 综合与预算检查
- [x] **lab05** [序列检测](../../../docs/courses/05-sequence.md#本机复现) — 课程采样复跑、定向无效拍参考差分保留、ICsprout55 综合与预算检查
- [x] **lab06** [同步 FIFO](../../../docs/courses/06-fifo.md#本机复现) — 原序列与独立软件队列双重校核、ICsprout55 综合与预算检查
- [x] **lab07** [APB 定时中断](../../../docs/courses/07-apb.md#本机复现) — 补接参考读回、相位对齐监视器、短周期测试与 ICsprout55 综合
- [ ] **lab08** [I²C 含 IO 顶层](../../../docs/courses/08-i2c.md#本机复现与时序迭代) — ICsprout55 9T SVT + `PDISDU`/`PDBSDU`（20 pF 开漏）三角建立/保持通过、门级 111/111；待界定 20 pF 外部引脚下 `max_slew` 适用范围（见 `lab08/sta-ss.rpt`）
- [x] **lab09** [两级流水 CPU](../../../docs/courses/09-cpu.md#本机复现与时序迭代) — ICsprout55 9T SVT 100 MHz，最早输入 0 ns，TT/SS/FF 三角全过，门级 24/24（`lab09/closure.log`、`gate.log`）
- [ ] **lab10** [串行 MAC16](../../../docs/courses/10-mac16.md#三本机复现与综合分析) — 9T LVT 4 位半字节流水版 6/6 黑盒 RTL & 门级全过，1 GHz TT `+0.212 ns`、FF `+0.457 ns`，**SS `−0.362 ns`（前端 Stage 0 控制耦合待解耦）**，TT 门级 VCD 功耗 ~3.91 mW 留档（`lab10/closure.log`、`power.tsv`；深度分析见 [serial-MAC16-Analysis.md](../../../docs/serial-MAC16-Analysis.md)）

## 待办与阻塞项

- [ ] **lab10（P0）**：控制逻辑与乘加反馈环解耦，把 SS 角 `−0.362 ns` 压正，实现无时序例外 1 GHz 三角全过
- [ ] **lab08（P1）**：明确 20 pF 外部 SDA 在 ICsprout55 GPIO 阈值下的 `max_slew` 验收口径
- [ ] **lab07（低优先级）**：保留中断相位与清除优先级分歧，待课程方确认
- [ ] **lab03（暂缓）**：米联客 MZ702P 实物上板

本机 `course-report/INDEX.md` 索引个人课程报告素材，分题与合并 Word 文档留待 Windows 排版。
