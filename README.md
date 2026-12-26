# EDA 技术 · 数字 IC 前端实验

## BG

《SWJTU-EDA技术》这门课程，提出了一些综合锻炼微电子学生数字前端EDA工程能力的实验练习，本项目根据原课程中提到的各项实验要求，整理为适用在Fedora Host 上的Vivado、yosys、icarus等对个人开发者许可友好或开源免费的工具链的任务书，并完成实现和做开源技术分享。

## Trails

| 编号 | 任务书 | 综合顶层 | 重点 |
| --- | --- | --- | --- |
| 01 | [2–4 译码器](docs/01-decoder.md) | `decoder2_4` | 真值表、组合逻辑与 LUT |
| 02 | [领航者 HDMI 彩带](docs/02-color-bar.md) | `color_bar` → 板级 wrapper | 720p 时序、发送 IP 和板级约束 |
| 03 | [米联客 ADV7611 输入输出](docs/03-adv7611.md) | MZ702P 工程 wrapper | I²C 配置、视频模型与跨时钟接口 |
| 04 | [分秒定时器](docs/04-timer.md) | `TIMER` | 进位与终值判定 |
| 05 | [连续四点序列检测](docs/05-sequence.md) | `SEQ_DETECTOR` | 有效采样、回绕和重叠窗口 |
| 06 | [同步 FIFO](docs/06-fifo.md) | `FIFO` | 并发读写、队列边界与存储映射 |
| 07 | [APB 定时中断](docs/07-apb.md) | `APB_BUS` | 总线访问、寄存器与中断优先级 |
| 08 | [I²C 寄存器从机](docs/08-i2c.md) | `i2c_slave` → `i2c_chip` | 故障注入、覆盖率与 20 pF 开漏 IO |
| 09 | [两级流水 CPU](docs/09-cpu.md) | `TWO_STAGE_CPU` | 课程参考模型、运算回写和 READ 回访 |
| 10 | [串行 MAC16](docs/10-mac16.md) | `mac16` | 吞吐、位宽和单元面积 |

在 Fedora 上完成十个从 RTL 设计、行为仿真到逻辑综合的实验。前三题用 Vivado 观察 Zynq-7000 的硬件资源，后七题用 Yosys 和 ABC 将 RTL 映射到标准单元。每题都要用波形解释功能，再用综合网表和资源报告解释实现代价。

[实验进度](todo.md)记录每题的实现与验证状态。[数字前端实验工作流](docs/frontend.md)说明 04～07 的验证平台和综合脚本要求，以及 08～09 的覆盖率、综合后 STA 迭代和门级复验。课程范围止于逻辑综合，彩带可选上板，ADV7611 工程保留上板待办。

[从 FPGA 到 ASIC 的静态时序分析](docs/asic-timing.md)沿 CPU 地址通路和 I²C 开漏引脚，讲解工艺库、负载电容和时序收敛。

## Layout

每题使用相同编号，例如 `lab04`。创建实验时按需建立以下目录。

```text
docs/                     十份任务书、公共流程与技术笔记
codebase/lab04/
  rtl/                    可综合 Verilog 源文件，扩展名 .v
  tb/                     验证顶层、激励、监视器和用例，按题目组织
  vivado/                 FPGA 题的工程重建 Tcl 和 IP 配置
constraints/              像素时钟与分板卡 XDC
scripts/                  公共仿真准备和综合入口
build/lab04/              本地日志、波形、网表及工程产物，Git 忽略
course-report/            个人课程报告和素材，Git 忽略
```

提交可重建工程的源文件。课程压缩包、厂商 RTL、第三方 IP 和标准单元库由使用者在本地准备，原件放在 `materials/` 或仓库外，工作副本放在 `build/`。

## Toolchains

本机基线为 Vivado 2026.1（含 XSim 和 Zynq-7000 器件支持）、Icarus Verilog 13、GTKWave、Verilator 5.046、Yosys 0.67+post 及其 ABC。脚本另用 Bash、Python 3、curl 和 sha256sum。以下命令从仓库根运行，先按任务书补齐对应源码。

### RTL 自检

下例适用于 01 和 02 的独立模块，仿真顶层为 `tb`。04～07 以 `sim` 为顶层，08～09 沿用配套工程入口。每题按实际依赖列出验证源和包含目录，避免把参考模型编入综合。

```bash
lab=lab01
bash scripts/sim.sh "$lab"
gtkwave "build/$lab/wave.vcd"
```

### Vivado 综合

实验 01 和 02 的独立模块使用 [批处理脚本](scripts/fpga.tcl)。以下以译码器为例，彩带像素核对应 `lab02` 和 `color_bar`。

```bash
mkdir -p build/lab01
(cd build/lab01 && vivado -mode batch -source ../../scripts/fpga.tcl -tclargs decoder2_4)
```

查看 `utilization.rpt` 和 `synth.dcp`。彩带模块另生成时钟和综合后时序报告。模块级综合省略板级 I/O，时钟偏斜估计受限。两道视频题的完整工程按各自任务书在 Vivado 中建立，使用 XSim 仿真和 Run Synthesis 综合顶层。

[领航者约束](constraints/navigator-7010/) 按正点原子底板 V3.9、`NAVIGATOR_ZYNQ_IO.xdc` 及 7010 示例工程整理。按顶层端口选用系统、按键与 LED、HDMI 发送三组约束。米联客工程使用自己的 XDC。

### Yosys 标准单元映射

08 使用 SKY130 HD 和 GPIOv2。[实验入口](scripts/vcs-lab.sh)调用[下载脚本](scripts/fetch-sky130.sh)获取配套 Liberty 和 IO 功能模型，按 SHA-256 校验并保存到 `build/sky130/`。接口和时序结果见 [I²C 任务书](docs/08-i2c.md#20-pf-开漏接口)。

04～07、09 和 10 首次运行 [下载脚本](scripts/fetch-lib.sh)，从 [OpenROAD Flow Scripts 的固定版本](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/tree/f18d8364c46bb0ae678444d3eb4195a6b0f81ba2/flow/platforms/nangate45/lib) 获取 Nangate45 typical Liberty（1.1 V、25 °C），校验 SHA-256 后保存为 `build/nangate.lib`。

```bash
bash scripts/fetch-lib.sh
bash scripts/asic.sh lab04 TIMER
```

[综合脚本](scripts/asic.sh) 读取对应 rtl 目录的 .v 文件，展开层次，用 `dfflibmap` 映射触发器、`abc` 映射组合逻辑，再检查网表并统计面积。查看 `build/lab04/synth.log` 和 `mapped.v`。带独立头文件或课程子工程的题目需按实际源清单设置搜索路径。时序预算和工具支持范围见[约束到网表](docs/frontend.md#约束到网表)。MAC16 原题的 55 nm 多工艺角指标不纳入本项目验收。

## Standard

每题保留可复现的运行命令、原理图、测试结果、时序波形及综合报告，辅以解释对应的硬件设计。FPGA 题记录器件、时钟和资源，标准单元题记录库版本、单元分布和面积。涉及外部模型或上板时，分别标明仿真与实测范围。

## Academic

鼓励使用AI技术辅助学习和处理工程难题，但切盼以锻炼自身理论技术与工程素养为首要目的。

## Licsence

仓库原创代码和文档采用 [MIT License](LICENSE)。课程资料、厂商工具、IP 和外部单元库遵循各自的许可。
