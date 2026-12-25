# EDA 技术 · 数字 IC 前端实验

在 Fedora 上完成十个从 RTL 设计、行为仿真到逻辑综合的实验。前三题用 Vivado 观察 Zynq-7000 的硬件资源，后七题用 Yosys 和 ABC 将 RTL 映射到标准单元。每题都要用波形解释功能，再用综合网表和资源报告解释实现代价。

**当前进度**　已整理任务书、板卡约束和公共脚本。各题 RTL、测试平台与结果待完成。课程验收止于逻辑综合，彩带可选上板。实验范围不含 ICC2、布局布线和工艺签核。

## 实验索引

| 编号 | 任务书 | 综合顶层 | 重点 |
| --- | --- | --- | --- |
| 01 | [2–4 译码器](docs/01-decoder.md) | `decoder2_4` | 真值表、组合逻辑与 LUT |
| 02 | [领航者 HDMI 彩带](docs/02-color-bar.md) | `color_bar` → 板级 wrapper | 720p 时序、发送 IP 和板级约束 |
| 03 | [米联客 ADV7611 输入输出](docs/03-adv7611.md) | MZ702P 工程 wrapper | I²C 配置、视频模型与跨时钟接口 |
| 04 | [分秒定时器](docs/04-timer.md) | `TIMER` | 进位与终值判定 |
| 05 | [连续四点序列检测](docs/05-sequence.md) | `SEQ_DETECTOR` | 有效采样、回绕和重叠窗口 |
| 06 | [同步 FIFO](docs/06-fifo.md) | `sync_fifo` | 并发读写、队列边界与存储映射 |
| 07 | [APB 定时中断](docs/07-apb.md) | `APB_BUS` | 总线访问、寄存器与中断优先级 |
| 08 | [I²C 寄存器从机](docs/08-i2c.md) | `i2c_slave` | 开漏总线、应答及协议覆盖 |
| 09 | [两级流水 CPU](docs/09-cpu.md) | `TWO_STAGE_CPU` | 逐拍记分板、访存和写回 |
| 10 | [串行 MAC16](docs/10-mac16.md) | `mac16` | 吞吐、位宽和单元面积 |

## 目录约定

每题使用相同编号，例如 `lab04`。创建实验时按需建立以下目录。

```text
docs/                     每题一份任务书
codebase/lab04/
  rtl/                    可综合 Verilog 源文件，扩展名 .v
  tb/                     自检平台 tb.sv，顶层 tb
  vivado/                 FPGA 题的工程重建 Tcl 和 IP 配置
constraints/              像素时钟与分板卡 XDC
scripts/                  公共仿真准备和综合入口
build/lab04/              本地日志、波形、网表及工程产物，Git 忽略
course-report/            个人课程报告和素材，Git 忽略
```

提交可重建工程的源文件。课程压缩包、厂商 RTL、第三方 IP 和标准单元库由使用者在本地准备，放在 `build/` 或仓库外。

## Fedora 工具链与运行

本机基线为 Vivado 2026.1（含 XSim 和 Zynq-7000 器件支持）、Icarus Verilog 13、GTKWave、Yosys 0.67+post 及其 ABC。脚本另用 Bash、Python 3、curl 和 sha256sum。以下命令从仓库根运行，先按任务书补齐对应源码。

### RTL 自检

普通 RTL 题使用 Icarus。测试平台将波形写入运行目录的 `wave.vcd`，失配时用 `$fatal` 报告时间、输入、期望值与实际值，全部通过后打印通过数。

```bash
lab=lab04
mkdir -p "build/$lab"
iverilog -g2012 -Wall -s tb -o "build/$lab/sim" codebase/"$lab"/rtl/*.v codebase/"$lab"/tb/*.sv
(cd "build/$lab" && vvp ./sim > sim.log)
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

首次运行 [下载脚本](scripts/fetch-lib.sh)，从 [OpenROAD Flow Scripts 的固定版本](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/tree/f18d8364c46bb0ae678444d3eb4195a6b0f81ba2/flow/platforms/nangate45/lib) 获取 Nangate45 typical Liberty（1.1 V、25 °C），校验 SHA-256 后保存为 `build/nangate.lib`。

```bash
bash scripts/fetch-lib.sh
bash scripts/asic.sh lab04 TIMER
```

[综合脚本](scripts/asic.sh) 读取该题全部 RTL，展开层次，用 `dfflibmap` 映射触发器、`abc` 映射组合逻辑，再检查网表并统计面积。查看 `build/lab04/synth.log` 和 `mapped.v`。各题保持同一库和映射流程，用于比较实现代价。MAC16 原题的 55 nm 多工艺角指标不纳入本项目验收。

## 实验记录

每题保留可复现的运行命令、测试结果、一段关键波形及综合报告。选取任务书中的一个边界用例，标出改变状态的时钟沿，解释对应的硬件结构。FPGA 题记录器件、时钟和资源，标准单元题记录库版本、单元分布和面积。涉及外部模型或上板时，分别标明仿真与实测范围。

## 许可

仓库原创代码和文档采用 [MIT License](LICENSE)。课程资料、厂商工具、IP 和外部单元库遵循各自的许可。
