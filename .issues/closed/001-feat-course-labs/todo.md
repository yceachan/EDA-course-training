# 001 · 十项实验验收记录

> 配套需求与关单标准见 [issue.md](issue.md)。

> 2026-12-26 关单。各题规格见[任务书索引](../../../README.md#trails)，下列报告路径相对于本机 `build/`。

## 验收范围

- **01～03（Vivado FPGA）**：保持原课程 Zynq-7000 Vivado 流程，不做 ASIC 改写（02 上板可选，03 暂不上板）。
- **04～07（RTL 验证 + 标准单元映射）**：按单题规格与《timer等参考.docx》保留独立 Golden/DUT/Monitor 比对，并执行 ICsprout55 55 nm 逻辑综合与最大延迟预算检查（见 `synth.log`、`budget.rpt`）。
- **08～09（ICsprout55 55 nm 综合、三角 STA 与门级复验）**：维持各自课程时钟目标（08 为 **50 MHz / 20 ns**，09 为 **100 MHz / 10 ns**），**不向 1 GHz 扩张**。
- **10（核心课题 `mac16`）**　ICsprout55 55 nm 下以 1 GHz 单周期约束检查三角时序、门控使能和电气规则，保留六个黑盒场景，功耗按[课程预算](../../../docs/courses/10-mac16.md#本项目验收范围)逐场景验收。

## 十题进度与证据

- [x] **lab01** [2–4 译码器](../../../docs/courses/01-decoder.md) — Icarus 与 XSim 四码自检、Vivado 模块综合与原理图分析（`lab01/sim.log`、`xsim/decoder.log`、`utilization.rpt`、`synth.dcp`）
- [x] **lab02** [领航者 HDMI 彩带](../../../docs/courses/02-color-bar.md) — 像素核整帧自检、领航者 7010 双时钟 BD 与综合（`lab02/sim.log`、`clocks.rpt`、`board.dcp`；上板可选）
- [x] **lab03** [米联客 ADV7611 I/O](../../../docs/courses/03-adv7611.md) — MZ702P BD、182 笔 ACK/NACK 与缩小视频帧 XSim 及顶层综合（`lab03/link.log`、`nack.log`、`board.dcp`）
- [x] **lab04** [分秒定时器](../../../docs/courses/04-timer.md#本机复现) — 保留原采样失配与对齐复跑、单拍规格检查、ICsprout55 综合与预算检查
- [x] **lab05** [序列检测](../../../docs/courses/05-sequence.md#本机复现) — 课程采样复跑、定向无效拍参考差分保留、ICsprout55 综合与预算检查
- [x] **lab06** [同步 FIFO](../../../docs/courses/06-fifo.md#本机复现) — 原序列与独立软件队列双重校核、ICsprout55 综合与预算检查
- [x] **lab07** [APB 定时中断](../../../docs/courses/07-apb.md#本机复现) — 补接参考读回、相位对齐监视器、短周期测试与 ICsprout55 综合
- [x] **lab08** [I²C 含 IO 顶层](../../../docs/courses/08-i2c.md#本机复现与时序迭代) — 50 MHz、20 pF，三角时序与分区电气检查通过，RTL 118/118，门级 111/111，分支 36/36（`lab08/closure.log`、`gate.log`、`course/sim/dut-coverage.txt`）
- [x] **lab09** [两级流水 CPU](../../../docs/courses/09-cpu.md#本机复现与时序迭代) — ICsprout55 9T SVT 100 MHz，最早输入 0 ns，TT/SS/FF 三角全过，门级 24/24（`lab09/closure.log`、`gate.log`）
- [x] **lab10** [串行 MAC16](../../../docs/courses/10-mac16.md#三本机复现与综合分析) — ICsprout55 9T LVT，1 GHz 单周期三角通过。相同黑盒测试台在 RTL 和零延迟门级均通过 6/6，每个场景收齐六组（`lab10/sim.log`、`gate.log`）

## lab10 签核记录

`bash codebase/lab10/run.sh` 返回 0。采用按有效拍门控、结果按字节写入、发送端按字节装载的结构优化版。保留全宽 CSA 反馈，未加入零前缀检测或按前缀位宽分段停钟。三角、门级回归和功耗分析共用 `lab10/closed.v`，SHA-256 为 `9b429367d74379c12fac932ed9a5a543dce02e779f16170814f959cb4aed4716`。共 433 个触发器、17 个门控单元，插入 110 个缓冲，单元面积 6,090.12 µm²。见 `closure.log`、`closed.log` 和[关键路径分析](../../../docs/serial-MAC16-Analysis.md#32-控制与数据路径解耦)。

| 工艺角 | 建立 ns | 保持 ns | 恢复 ns | 移除 ns | 门控建立 ns | 门控保持 ns |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| TT 1.20 V 25 °C | +0.42792 | +0.05085 | +0.64464 | +0.03009 | +0.43095 | +0.09074 |
| SS 1.08 V 125 °C | +0.05289 | +0.10829 | +0.56613 | +0.05157 | +0.07385 | +0.14775 |
| FF 1.32 V −40 °C | +0.54083 | +0.02101 | +0.68374 | +0.00969 | +0.54083 | +0.04414 |

`sta-{tt,ss,ff}.rpt` 各覆盖 17 个使能端的建立和保持检查，三角 TNS 均为 0，无电气违例。时序和功耗均采用理想时钟、无布线寄生的综合后模型，未使用时序例外。

TT 1 GHz 下，`gate.vcd` 的场景 0、1、2 各取完整六组窗口 171 ns，OpenSTA 估算平均总功耗分别为 **1,946.943、1,954.064、1,944.545 µW**。各窗口均标注 4,510 个引脚，未标注数为 0。最差场景较未门控版（`fc80915`）的 4,282.530 µW 下降 54.4%，距预算剩 45.936 µW。见 `power.tsv`、`power-{0,1,2}.rpt`。

同一网表的额外负载对照中，六组 `FFFF × FFFF` 和六组全位宽随机数（混合模式）的窗口平均功耗分别为 2.061、2.200 mW，均超过课程场景预算。两项用于评估输入分布的影响，见本机 `lab10/lowpower-2mw/fixed/extra/power-{1,4}.rpt`。

## lab08 分区验收

`bash scripts/vcs-lab.sh lab08` 返回 0。`lab08/closed.v` 在分区前后 SHA-256 均为 `0013d2b1f3a39a8f15b51c51f2cf3be326954153adf129b8dc7b6397281bcdcb`。各角检查 1,439 条内部网络。SS 角 SDA 的 PAD 最差转换时间为 1.61035 ns，距 GPIO 上限尚有 6.38965 ns。原全局 1 ns 对照在 TT、SS、FF 仍分别报告 3、4、3 处违例，见 `slew-global-1ns-{tt,ss,ff}.rpt`。隔离副本把核内上限收紧到 0.1 ns 后，三角均检出内部违例，`close.sh` 返回 3。

## 范围外事项

- **lab07** 保留中断相位与清除优先级分歧，待课程方确认。
- **lab02、lab03** 实物上板另行安排。

本机 `course-report/INDEX.md` 索引个人课程报告素材，分题与合并 Word 文档留待 Windows 排版。
