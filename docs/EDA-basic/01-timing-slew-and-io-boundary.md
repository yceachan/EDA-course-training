---
title: 时钟周期、边沿转换时间与芯片边界约束
tags: [EDA, STA, Slew, GPIO, I2C, Open-Drain, SDC]
note_types: Cognition
created: 2026-12-26
updated: 2026-12-26

---

# 时钟周期、边沿转换时间与芯片边界约束

**Abstract**　在数字 IC 静态时序分析中，时钟周期（Clock Period）、信号边沿转换时间（Slew / Transition Time）、通信总线速率（Bus Bitrate）与引脚翻转频率经常以相同的“ns / MHz”量纲出现，却对应完全不同的物理机制与验收规则。本文以 `lab08`（ICsprout55 55 nm 含 IO 顶层 I²C 从机，50 MHz 系统时钟，20 pF 外部负载）与 `lab10`（MAC16 1 GHz 核心模块）的实测签核数据为对照，系统厘清四个时间量纲的物理边界、Liberty 阈值与降额换算、核心域与 IO 域约束分区，以及开漏引脚在工具模型与真实板级上拉之间的差异。

## 四个易混淆时间指标的物理边界

数字系统中带时间或频率单位的指标必须先锚定其物理对象，切忌仅凭数值相同而混为一谈。以本仓库两个典型实验的 “1 ns” 为例：

| 对比维度 | MAC16（`lab10`）中的 1 ns | I²C（`lab08`）中的 1 ns | I²C（`lab08`）中的 8 ns |
| --- | --- | --- | --- |
| 对应的物理量 | 主时钟周期 $T_{\text{clk}}$ | 核内最大转换时间 `max_transition` | GPIO 引脚库最大转换时间 |
| SDC / Liberty 来源 | `create_clock -period 1` | 原课程 `syn.tcl` 的 `set_max_transition 1` | `io_ss.lib` 中 `pin (PAD)` 的 `max_transition : 8` |
| 物理含义 | 相邻两个时钟上升沿的间隔（1 GHz） | 单个信号边沿从低到高或从高到低的陡峭度上限 | 外部 PAD 允许的最慢单次边沿转换时间 |
| 所属检查类别 | 路径时序检查（Setup） | 电气设计规则检查（DRC / Max Slew） | 电气设计规则检查（DRC / Max Slew） |
| 降低工作频率能否消除违例 | 能（周期变长直接增加 Setup 裕量） | **不能**（单次翻转仍需给同一负载电容充放电） | **不能**（取决于驱动能力与总负载电容） |

> [!important]
> **常见认知纠偏**：`max_transition : 8`（8 ns）是工艺库为 GPIO 规定的**单次边沿转换上限**，而不是要求每次翻转必须耗费 8 ns，更不能取倒数 $1/(8\text{ ns}) = 125\text{ MHz}$ 当作引脚的最高工作频率。同理，一个工作在 50 MHz（周期 20 ns、半周期 10 ns）的方波信号，完全可以拥有 1.6 ns 的单次边沿转换时间；即便它每秒只翻转一次，若单次边沿超过 1 ns，在全局 `set_max_transition 1` 下依然会报违例。

在嵌入式与板级设计中，可以用商用 MCU 的 GPIO 规格建立量级直觉。例如 STM32H743 在 3.3 V、最高速档、开启 IO 补偿、50 pF 负载条件下，最高方波翻转频率标称为 100 MHz（半周期 5 ns），其 10%～90% 单边沿转换上限为 3.3 ns。这组数据同时给出了三个独立维度：**频率（100 MHz）决定半周期窗口（5 ns），边沿时间（3.3 ns）决定波形是否能在一个半周期内充分摆动到稳定电平，负载电容（50 pF）则决定驱动级所需电流**。

## 边沿转换时间（Slew）的物理机制与库表口径

### 电容充放电与量级差距

MOS 输出级翻转时，驱动管向节点总电容 $C_{\text{total}}$ 注入或抽取电荷：

$$
I = C_{\text{total}}\frac{dV}{dt}, \qquad \Delta t \propto R_{\text{eq}} C_{\text{total}}
$$

在 55 nm 芯片中，核心逻辑门与外部 PAD 面对的电容相差三个数量级：

- **核内标准单元网络**：典型扇出负载为几 fF 到几十 fF（$10^{-15}\text{ F}$ 级），例如 `lab08` 核内寄存器到组合逻辑仅约数 fF，单级边沿通常在几十 ps 到几百 ps。
- **芯片外部 IO 引脚（SDA）**：`lab08` 在 SS 角（1.08 V 核心 / 2.97 V IO，125 °C）下的总电容为外接负载 `20 pF` 与双向 PAD 自身寄生电容 `1.30552 pF` 之和，合计 **21.30552 pF（21,305.52 fF）**。

同一驱动电流下，21.3 pF 负载的电压爬坡速度天然比核内门慢数十倍。这正是芯片边界必须配置大尺寸 3.3 V IO 驱动单元（如 ICsprout55 的 `PDBSDU` 双向 PAD 与 `PDISDU` 输入 PAD），且核内与 IO 具备截然不同 `max_transition` 上限的物理根源。

### 传播延迟（Delay）与转换时间（Slew）的区分

在非线性延迟模型（NLDM）的时序报告中，新手常把单级 `Slew` 误当作要再叠加一次的额外延迟。以 `lab08` SS 角从机拉低 SDA（发送 ACK）的实测关键路径（`build/lab08/sta-ss.rpt`）为例：

| 路径节点 | 本级 Slew (ns) | 本级 Delay (ns) | 累计 Arrival Time (ns) | 物理意义 |
| --- | ---: | ---: | ---: | --- |
| 内部寄存器 `Q` | 0.03275 | 0.20482 | 0.20482 | 发射时钟到核内寄存器输出 |
| 核内组合逻辑输出 | 0.70833 | 0.54957 | 0.75439 | 核内译码与控制网络延迟 |
| GPIO `PDBSDU/OE` 输入 | 0.94443 | 0.00000 | 0.75439 | 核心域到 IO 使能端（理想零线延迟） |
| GPIO `PDBSDU/PAD` → `SDA` | **1.46848** | **3.51784** | **4.27223** | IO 下拉使能传播延迟（3.52 ns）与输出下降边沿（1.47 ns） |

逐级推进的严格规则是：**本级 `Delay` 累加进路径 `Arrival Time`，本级输出 `Slew` 则作为下一级 NLDM 二维查找表（Input Slew × Output Load）的输入索引**。上述路径在 50 MHz（$T_{\text{clk}}=20\text{ ns}$）、不确定度 0.5 ns、外部输出预算 12 ns 下，芯片内允许最晚到达时间为 $20 - 0.5 - 12 = 7.5\text{ ns}$，因此 Setup 裕量为：

$$
7.5 - 4.27223 = +3.22777\text{ ns} \quad (\text{MET})
$$

这说明 **Setup/Hold 全通过与 Max Slew 违例完全可以同时出现**：前者检查信号是否赶上时钟采样沿，后者检查波形边沿是否过缓（过缓会增大下级短路功耗、降低抗噪裕度甚至超出 NLDM 表征范围）。

### 不同工艺库的 Slew 阈值与降额换算

跨核心库与 IO 库混合分析时，必须核对各自 Liberty 头部的阈值百分比与降额系数（`slew_derate_from_library`）。在 ICsprout55 v2 中：

- **核心库（`svt_*.lib`）**：阈值跨度为 **20%～80%**（跨度 60%），无额外 0.5 降额。
- **IO 库（`io_*.lib`）**：阈值跨度为 **30%～70%**（跨度 40%），且 `slew_derate_from_library : 0.5`。

当外部约束给顶层输入端口（`rst_n`、`scl`）施加 `set_input_transition 0.8`（按核库或主库标尺）时，OpenSTA 将其换算到 IO 库标尺下的数值为：

$$
t_{\text{slew, IO}} = 0.8 \times \frac{0.70 - 0.30}{0.80 - 0.20} \div 0.5 = 1.06667\text{ ns}
$$

这就是为什么即便外部只写了 0.8 ns 的输入边沿，在“全局 1 ns”检查下 `rst_n` 和 `scl` 的 PAD 端仍然报出 **1.06667 ns > 1.0 ns** 的违例。不读 Liberty 头部阈值定义，仅看报错数字根本无法定位这 0.06667 ns 的来源。

## 核心域与 IO 边界的约束分区

```mermaid
flowchart TD
    subgraph Chip["芯片顶层 i2c_chip（分区约束）"]
        Core["核内数字域 i2c_slave\n1.08 V SS / 50 MHz\n约束：min(1 ns, 核库上限)\n共检查 1,439 条内部网络"]
        Pad["3.3 V IO 边界 PDBSDU / PDISDU\n2.97 V SS\n外侧约束：GPIO 库限 8 ns\n内侧 C / OE 引脚仍归核内 1 ns"]
        Core -->|"OE（核内检查）"| Pad
        Pad -->|"C（核内检查）"| Core
    end
    Pad -->|"PAD（20 pF 外部负载 + 1.31 pF 自容）"| Bus["板级 SDA 总线 + 外部上拉电阻"]
```

课程原脚本 `i2c/syn/syn.tcl` 的综合对象是不含 PAD 的 `i2c_slave`，因此 `set_max_transition 1 [get_designs i2c_slave]` 原本就只约束核内逻辑。将其升级为含实际 IO PAD 的 `i2c_chip` 后，若继续把 1 ns 粗暴施加到芯片外侧 PAD，就会与 20 pF 外部电容的物理规律直接冲突（SS 角 SDA 最差 Slew 为 1.61035 ns，必然产生 −0.61035 ns 违例）。

合理的签核口径是**按物理边界分区检查**（本仓库 `scripts/timing.tcl` 的实现方式）：

1. **全网库限检查**：先按各自 Liberty 上限检查全部引脚、最大扇出与最大电容，外侧端口与 PAD 遵循 GPIO 库的 8 ns 上限（SS 角 SDA 裕量 $+6.38965\text{ ns}$）。
2. **核内严控检查**：单独对全部 1,439 条内部网络（含 PAD 朝向核心的 `C`、`OE` 引脚）施加 1 ns 与核库上限的更严值，并经故障注入验证（收紧至 0.1 ns 时脚本返回非零错误码）。
3. **保留对照基线**：同步保留原全局 1 ns 报告（`slew-global-1ns-{tt,ss,ff}.rpt`），确保验收边界透明可复核，不掩盖任何约束口径变动。

## 开漏总线（Open-Drain）的库模型与真实板级上拉

`lab08` 将双向 IO 配置为标准 I²C 开漏驱动（`.A(1'b0), .OE(~oe_n), .PU(1'b0), .PD(1'b0)`）：

- **主动拉低（`OE=1`）**：芯片内部下拉晶体管导通，将 21.3 pF 总电容放电至低电平。SS 角下降沿 Slew 实测 **1.46848 ns**，这一过程由 GPIO 驱动能力主导。
- **被动释放（`OE=0`）**：输出级进入高阻态（Hi-Z），总线电压回升完全依赖板级外部上拉电阻 $R_p$ 给总线电容 $C_b$ 充电。Liberty 报告的上升沿最差值 **1.61035 ns** 仅反映推挽/库模型下的单元特性，**不能直接等同于真实开漏总线的上升时间**。

对于单极点 RC 充电，电压从 30% 上升到 70% 所需时间为：

$$
t_r = R_p C_b \ln\!\left(\frac{1 - 0.3}{1 - 0.7}\right) = R_p C_b \ln\!\left(\frac{7}{3}\right) \approx 0.8473\, R_p C_b
$$

以典型的 $R_p = 4.7\text{ k}\Omega$、$C_b = 21.3\text{ pF}$ 估算，真实板级上升时间约为 **84.8 ns**（若是 10%～90% 口径则约 $2.2 R_p C_b \approx 220\text{ ns}$）。

> [!warning]
> **总线速率与芯片时钟的分离**：在 `lab08` 中，50 MHz（20 ns）是从机内部数字逻辑的采样时钟；课程测试台驱动的 `SCL` 数据位间隔约 300 ns（约 3.3 MHz 仿真加速，非标准 100 kHz / 400 kHz / 1 MHz Fm+ 固定速率）。在真实板级评估 I²C 能否跑通 400 kHz 快速模式或 1 Mbit/s Fm+ 时，必须联合核算上拉电阻 $R_p$、总线电容 $C_b$、芯片灌电流能力 $I_{\text{OL}}$ 与外部器件的 `t_SU;DAT` / `t_HD;DAT`，而不能仅看芯片内部 50 MHz 的综合报告。

> [!note]
> **Ref:** [NXP I²C 总线规范 UM10204](https://www.nxp.com/docs/en/user-guide/UM10204.pdf) | [STM32H743 数据手册表 53](https://www.st.com/resource/en/datasheet/stm32h743ai.pdf#page=142) | [TI I²C 上拉电阻设计指南 SLVA689](https://www.ti.com/lit/an/slva689/slva689.pdf) | [lab08 任务书与分区验收](../courses/08-i2c.md) | [从 FPGA 到 ASIC 的静态时序分析](../asic-timing.md)
