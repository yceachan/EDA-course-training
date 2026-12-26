# EDA 技术 · 数字 IC 前端实验

## BG

《SWJTU-EDA技术》这门课程，提出了一些综合锻炼微电子学生数字前端EDA工程能力的实验练习，本项目根据原课程中提到的各项实验要求，整理为适用在Fedora Host 上的Vivado、yosys、icarus等对个人开发者许可友好或开源免费的工具链的任务书，并完成实现和做开源技术分享。

## Trails

十个实验按工具链与训练目标分为四组，整体范围止于逻辑综合与综合后 STA（彩带可选上板，ADV7611 保留上板待办）。十题验收记录见 [001-feat-course-labs/todo.md](.issues/closed/001-feat-course-labs/todo.md)。

| 编号 | 组别 | 任务书 | 顶层 | 重点 |
| :---: | --- | --- | --- | --- |
| 01 | FPGA | [2–4 译码器](docs/courses/01-decoder.md) | `decoder2_4` | 真值表、组合逻辑与 LUT |
| 02 | FPGA | [领航者 HDMI 彩带](docs/courses/02-color-bar.md) | `color_bar` → 板级 wrapper | 720p 时序、双时钟 BD 与发送 IP |
| 03 | FPGA | [米联客 ADV7611 I/O](docs/courses/03-adv7611.md) | MZ702P wrapper | I²C 配置、视频模型与跨时钟接口 |
| 04 | RTL | [分秒定时器](docs/courses/04-timer.md) | `TIMER` | 进位、终值判定与双轨比对 |
| 05 | RTL | [连续四点序列检测](docs/courses/05-sequence.md) | `SEQ_DETECTOR` | 有效采样、模 16 回绕与无效拍门控 |
| 06 | RTL | [同步 FIFO](docs/courses/06-fifo.md) | `FIFO` | 并发读写、队列边界与存储映射 |
| 07 | RTL | [APB 定时中断](docs/courses/07-apb.md) | `APB_BUS` | 总线访问、寄存器与中断优先级 |
| 08 | ASIC | [I²C 寄存器从机](docs/courses/08-i2c.md) | `i2c_slave` → `i2c_chip` | 50 MHz、故障注入、覆盖率与 20 pF 开漏 IO |
| 09 | ASIC | [两级流水 CPU](docs/courses/09-cpu.md) | `TWO_STAGE_CPU` | 100 MHz、课程 Golden 对照、覆盖率与三角 STA |
| **10** | **Core** | **[串行 MAC16](docs/courses/10-mac16.md)** | **`mac16`** | **55 nm 1 GHz 高频架构、无例外三角 STA 与黑盒门级复验** |

**专题索引（`docs/`）**

- [数字前端实验工作流](docs/frontend-workflow.md) — 04～07 验证平台、标准单元映射、覆盖率与 OpenSTA 流程
- [EDA 前端基础与工程基本素养](docs/EDA-basic/README.md) — 时钟与 Slew/IO 边界、多工艺角与 MCP 边界、低功耗 PPA 权衡及 RTL/验证素养
- [十题开源设计分享](docs/courses-design/README.md) — 按 FPGA 视频链路、经典 RTL、55 nm ASIC 收敛与 1 GHz 低功耗 MAC16 四条主线拆解设计
- [串行 MAC16 赛题工程难度与 55 nm 高频收敛分析](docs/serial-MAC16-Analysis.md) — 1 GHz 时序、300 µW 功耗、工艺与工具边界深度研究
- [从 FPGA 到 ASIC 的静态时序分析](docs/asic-timing.md) — 工艺库、负载电容、开漏引脚与时序收敛原理
- [十题验收记录（Issue 001）](.issues/closed/001-feat-course-labs/todo.md) — [目标与关单条件](.issues/closed/001-feat-course-labs/issue.md)

## Core Course · lab10-serial-MAC16

- **集创原题**：源自第十届全国大学生集成电路创新创业大赛“华大九天”企业命题——在浙江创芯 55 nm 工艺下设计 16-bit 串行输入（1 Gbps, MSB 先入, 组间空闲 0～5 拍）、24-bit 串行输出的乘积累加器（支持相邻和 `mode=0`、累计和 `mode=1`、中途切换 `0→1` 与粘性溢出 `carry`）。原题考核 1 GHz 三工艺角（TT/SS/FF）时序与逻辑综合功耗 ≤ 300 µW，且[总决赛补充说明](https://univ.ciciec.com/h-nd-1092.html)禁用 `set_multicycle_path`/`set_false_path`/`set_disable_timing`。
- **核心挑战**：
  - **55 nm SS 角逐拍 1 GHz**：1.08 V / 125 °C 下扣除时钟不确定度与触发器开销后，单拍净组合预算仅约 625 ps（约 4～6 级门），不能用多周期例外绕过，必须在架构上利用 16 拍输入窗拆解乘加并解耦高扇出控制逻辑；
  - **吞吐差与切换冲突**：16 拍进、24 拍出，需用同步 FIFO 吸收峰值排队，并处理 `mode` 切换“清空状态”与“六组全收齐”之间的规格冲突；
  - **300 µW 功耗墙**：1 GHz 下单拍能耗上限仅 0.3 pJ，时序单元与时钟翻转本身即占大头。课程版通过有效拍门控和按字节搬运数据降低功耗，按[课程预算](docs/courses/10-mac16.md#本项目验收范围)验收。

- My Design ：
  - 1G Hz 时序收敛
  - 2 mW 功耗
  - 流水线CSA、4bit进位加法链、自动时钟门控优化功耗； see [04-mac16-1ghz-low-power-design.md](docs/courses-design/04-mac16-1ghz-low-power-design.md)

```bash
bash codebase/lab10/run.sh
```

## Layout

每题使用统一编号（如 `lab04`），公开仓库只提交可重建工程的原创源码、约束与文档：

```text
docs/                     专题技术笔记与公共工作流
  courses/                十份实验任务书（01～10）
codebase/labXX/           rtl/ 可综合 Verilog、tb/ 验证平台、timing.sdc 与 vivado/
constraints/              领航者 Zynq-7010 板级与像素时钟 XDC
scripts/                  仿真、Vivado/Yosys 综合、OpenSTA 构建与 PDK 拉取脚本
materials/                本地课程原件与校验清单（Git 忽略）
build/                    本地日志、波形、网表、PDK 与 OpenSTA 缓存（Git 忽略）
course-report/            个人课程报告素材（Git 忽略）
```

## Toolchains

基线环境：**Fedora x86_64** · Icarus Verilog 13 · GTKWave · Verilator 5.046 · Yosys 0.67+post (ABC) · OpenSTA 3.2.0（Vivado 2026.1 仅用于 01～03）。

### Setup

```bash
# 1. Fedora 安装仿真、综合与 OpenSTA 编译依赖
sudo dnf install iverilog gtkwave verilator yosys graphviz tcl8 \
    gcc-c++ make cmake ninja-build flex bison zlib-devel readline-devel \
    git curl tar bzip2 cpio rpm python3

# 2. 跟踪 OpenSTA master 按提交编译缓存（build/sta-power/），或用 STA=/path/to/sta 覆盖
bash scripts/fetch-sta.sh

# 3. 拉取并 SHA-256 校验 ICsprout55 55 nm（SVT/LVT/HVT 三角 NLDM + 3.3V GPIO）
bash scripts/fetch-ics55.sh
```

### Quick Run

仓库顶层提供 [justfile](justfile)（单一映射表维护于 [scripts/lab.py](scripts/lab.py)），支持按题号或别名（`decoder`、`hdmi`、`adv7611`、`timer`、`seq`、`fifo`、`apb`、`iic`/`i2c`、`cpu`、`mac`/`mac16`）调用，并支持进入 `codebase/labXX/` 目录后省略题号直接执行：

```bash
just                  # 查看分组命令菜单
just doctor           # 检查开源工具链、OpenSTA 与 ICsprout55 PDK 状态
just labs             # 查看全部 10 题编号、别名与时钟配置
just run mac          # 运行 lab10 完整 1 GHz 三角签核与功耗验收（支持 just mac16 svt|lvt|hvt）
just sta iic ss       # 查看 lab08 SS 角时序与分区 Slew 报告
just summary          # 汇总全十题实测面积、时序与功耗看板

# 在子目录内自动识别当前实验，无需携带题号：
cd codebase/lab10 && just sim && just lint && just sta ss
```

也可直接调用底层脚本：

| 组别 | `just` 入口 | 底层脚本入口 | 说明 |
| --- | --- | --- | --- |
| 环境准备 | `just setup` | `bash scripts/fetch-sta.sh && bash scripts/fetch-ics55.sh` | 编译 OpenSTA 并拉取 ICsprout55 55 nm |
| 01～03 FPGA | `just run decoder` / `hdmi` / `adv7611` | `scripts/sim.sh`、`scripts/video.sh`、`scripts/video-sim.sh` | Vivado OOC/BD 综合与 XSim 链路仿真 |
| 04～07 RTL | `just run timer` / `seq` / `fifo` / `apb` | `codebase/lab04/run.sh`、`scripts/rtl.sh` | Golden/DUT 双轨比对 + ICsprout55 综合 |
| 08～09 ASIC | `just run iic` / `cpu` | `scripts/vcs-lab.sh` + `scripts/coverage.sh` | 50/100 MHz 三角 STA、覆盖率与门级复验 |
| 10 MAC16 | `just run mac` / `just power` | `bash codebase/lab10/run.sh` | 1 GHz 无例外三角 STA、门级复验与 VCD 功耗 |

<a id="yosys-标准单元映射"></a>

> 详细脚本参数、领航者/米联客约束与工具差异见 [数字前端实验工作流](docs/frontend-workflow.md)。

## Standard

每题保留可复现的运行命令、原理图、测试结果、时序波形及综合报告，辅以解释对应的硬件设计。FPGA 题记录器件、时钟和资源，标准单元题记录库版本、单元分布和面积。涉及外部模型或上板时，分别标明仿真与实测范围。

## Academic

鼓励使用AI技术辅助学习和处理工程难题，但切盼以锻炼自身理论技术与工程素养为首要目的。

## License

仓库原创代码和文档采用 [MIT License](LICENSE)。课程资料、厂商工具、IP 和外部单元库遵循各自的许可。
