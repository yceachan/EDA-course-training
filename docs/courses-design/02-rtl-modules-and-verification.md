---
title: 经典数字模块 RTL 设计与双轨验证架构（实验 04～07）
tags: [RTL, Verification, Golden-Model, FIFO, APB, ICsprout55]
note_types: Cognition
created: 2026-12-26
updated: 2026-12-26

---

# 经典数字模块 RTL 设计与双轨验证架构（实验 04～07）

**Abstract**　实验 04～07 涵盖微电子本科最经典的四个同步控制与接口模块：分秒定时器（`TIMER`）、连续四点序列检测器（`SEQ_DETECTOR`）、同步 `FIFO` 与 `APB_BUS` 定时中断外设。本篇以统一架构视角解析四题的 RTL 状态机与边界语义，复盘双轨验证平台（`FAKE_CPU` + `DUT` + `GOLDEN_MODEL` + `MONITOR`）中暴露的四类真实规格/参考平台分歧，并汇总四题在 ICsprout55 55 nm 9T SVT 工艺下的标准单元综合映射与面积/预算数据。

## 四题统一验证与综合框架

四项实验共享同一套工业前端验证拓扑与开源综合流程（[scripts/rtl.sh](../../scripts/rtl.sh)、[scripts/asic.sh](../../scripts/asic.sh)）：

```mermaid
flowchart TD
    CPU["激励发生器 FAKE_CPU"] --> DUT["待测设计 DUT (原创可综合 RTL)"]
    CPU --> GOLD["独立参考模型 GOLDEN_MODEL"]
    DUT --> MON["比对监视器 MONITOR (四态 !== 检查)"]
    GOLD --> MON
    DUT --> SYN["Yosys + ABC → ICsprout55 9T SVT 映射与预算检查"]
```

在验证中坚持两项铁律：**保留课程参考 RTL 的真实行为（不私改参考代码掩盖分歧）**，同时**额外建立完全独立于课程代码的单拍规格测试台（`tb.sv`）**，用最短反例波形把“实现缺陷”与“参考规格分歧”拆开呈现。

---

## 一、实验 04：`TIMER` 分秒定时器

### 硬件架构与零时长边界

`TIMER`（[codebase/lab04/rtl/TIMER.v](../../codebase/lab04/rtl/TIMER.v)）由 `running` 状态位、3 位 `MINUTE`、6 位 `SECOND` 和组合比较器构成。设计的核心难点在“零定时目标（`00:00`）与启动拍的即时响应”：

```verilog
wire active    = START || running;
wire at_target = {MINUTE, SECOND} == {TIME_MIN, TIME_SEC};
assign TIME_UP = RST_B && active && at_target;
```

- 当 `TIME_MIN=0, TIME_SEC=0` 时，只要 `START` 拉高，组合逻辑在当前拍即刻产生 `TIME_UP=1`，且下一个时钟沿不会把 `running` 置 1（防止多计一拍）。
- 常规计时中，`SECOND` 在 59 回绕至 0 并向 `MINUTE` 进位；命中目标值后 `running` 清零，计时停止并保持终值。

### 验证坑复盘：复位边界的采样错位

运行课程原始参考平台（`raw.log`）时，89 个有效采样点中出现 1 处失配（`monitor_error=1`）。逐拍追踪波形后发现，失配并非逻辑错误，而是原始参考测试台在复位撤销与 `START` 驱动沿之间存在一拍采样对齐差。保留原始失配证据后，按正确采样相位对齐复跑（`aligned.log`）达到 `89/89, monitor_error=0`，独立规格平台更覆盖了 802 拍进位、零时长、停计与异步复位检查。

---

## 二、实验 05：`SEQ_DETECTOR` 连续四点序列检测

### 模 16 差值与饱和游程计数

`SEQ_DETECTOR`（[codebase/lab05/rtl/SEQ_DETECTOR.v](../../codebase/lab05/rtl/SEQ_DETECTOR.v)）需要在 4 位无符号输入流中检测连续 4 个满足 `MODE=0`（递增 +1）、`MODE=1`（递减 −1）或 `MODE=2`（相等）的有效样本，且允许模 16 回绕（如 `15 → 0` 递增、`0 → 15` 递减），并屏蔽 `IN_VALID=0` 或 `MODE=3` 的无效拍。

RTL 仅用 **8 个触发器**（4 位 `prev` + 2 位 `mode_q` + 2 位饱和长度 `length`）即完成全部状态记忆：

```verilog
wire valid      = IN_VALID && (MODE != 2'd3);
wire [3:0] delta = DATA_IN - prev; // 4 位自然模 16 减法：+1 为 4'd1，-1 为 4'd15
wire follows    = (MODE == mode_q) &&
                  ((MODE == 0 && delta == 4'd1)  ||
                   (MODE == 1 && delta == 4'd15) ||
                   (MODE == 2 && delta == 4'd0));

assign OUT_VALID = valid && follows && (length == 2'd3);
assign DATA_OUT  = OUT_VALID ? DATA_IN : 4'd0;
```

- **利用无符号溢出简化回绕**：4 位无符号减法 `DATA_IN - prev` 自动覆盖 `0 - 15 = 1`（递增回绕）和 `15 - 0 = 15`（递减回绕），无需任何分支特判。
- **滑动窗口重叠命中**：当连续第 4 个点命中后，`length` 饱和维持在 3 而非清零，因此第 5、第 6 个延续点可继续逐拍输出 `OUT_VALID=1`。
- **无效拍冻结历史**：`always` 块以 `else if (valid)` 门控，使无效拍既不触发输出，也不污染已积累的 `prev` 与 `length`。

### 验证对比

课程原始平台的采样时刻存在相位偏差（`course.log` 报 `error=47`），调整到规范时钟沿后采样（`sampled.log`）完全通过，独立规格测试台另完成 20 拍边界定向验证（含模 16 回绕、无效第 4 拍与重叠窗口）。

---

## 三、实验 06：`FIFO` 同步队列与并发读写边界

### 满空判别与并发读写语义

`FIFO`（[codebase/lab06/rtl/FIFO.v](../../codebase/lab06/rtl/FIFO.v)）实现 4 深度 × 8 位同步队列，使用 2 位读指针 `head`、2 位写指针 `tail` 与 3 位占用计数器 `used`（取值 `0..4`）：

- **区分满与空**：当 `head == tail` 时，仅靠两指针无法区分满（`used==4`）或空（`used==0`）；单独维护 `used` 计数器让 `FULL = (used == 4)` 与 `EMPTY = (used == 0)` 成为纯组合直接比较，逻辑简洁且易于综合。
- **无复位存储阵列**：4×8 位载荷数组 `data[0:3]` 不接入异步复位（映射为 32 个 `EDFFQX1_9TSVT`），复位仅清零 `head/tail/used` 与 `FIFO_OUT`，依靠写先于读保证有效条目不含未定义值，符合真实 ASIC 寄存器堆设计习惯。
- **满空边界的并发读写取舍**：按沿前状态独立门控 `push = WR_EN && !FULL`、`pop = RD_EN && !EMPTY`：

| 沿前占用 `used` | `WR_EN=1, RD_EN=1` 时接受的操作 | 沿后 `used` | 关键语义 |
| :---: | --- | :---: | --- |
| 0（空） | 仅接受写（屏蔽空读） | 1 | `FIFO_OUT` 保持旧值，新数据入队供后续读取 |
| 1～3 | 同时读出旧队首并写入新队尾 | 不变 | 吞吐无气泡，顺序严格 FIFO |
| 4（满） | 仅接受读（屏蔽满写） | 3 | 读出旧队首并释放一槽，被拒写入的数据不会混入队列 |

独立软件队列测试台（`tb.sv`）专门在 `used=4` 时施加满写 `99` 及并发读写写入 `100`，验证两笔超限写均被正确拦截，且旧队首 `1` 无损读出。

---

## 四、实验 07：`APB_BUS` 定时中断与参考分歧剖析

### 协议状态与寄存器语义

`APB_BUS`（[codebase/lab07/rtl/APB_BUS.v](../../codebase/lab07/rtl/APB_BUS.v)）工作在 25 MHz（40 ns 周期），遵循 AMBA APB 两拍无等待协议：**建立期（Setup Phase，`PSEL=1, PENABLE=0`）** 稳定地址与写数据，**访问期（Access Phase，`PSEL=1, PENABLE=1`）** 末沿完成写提交（`wr = PSEL && PENABLE && PWRITE`）。

映射两个核心寄存器：`PADDR=0` 为控制寄存器 `EX_CON`（bit 1 启动、bit 2 中断使能、bit 3 清除中断），`PADDR=1` 为 32 位定时初值 `EX_TO`（复位默认 `32'hFFFFFFFF`）。

### 本题最核心的两项验证发现

1. **揭露“高阻假通过”陷阱**：课程原始测试顶层遗漏了 `APB_BUS_GOLDEN` 例化，导致读任务采集到未驱动的高阻 `PRDATA_GOLDEN = 32'hZZZZ_ZZZZ`，但原脚本仍打印 `Test Pass`。补全参考例化并改用四态检查后，才真正核对出 `0xFFF0`、`0xFFFF` 的两次有效读回。
2. **明确记录参考实现的协议相位与优先级分歧**：
   - **写入时机分歧**：课程参考 RTL 在 APB 建立期即生效写入，而规范 APB 应在访问期末沿提交，导致启动与清除中断均相差恰好 1 个周期（299 个采样点中同拍对比在 11,944 ns 和 12,064 ns 出现 2 处差异；将参考侧前移 1 拍做相位对齐后 299/299 完全一致）。
   - **溢出与清除同拍冲突**：当计数命中与 `OVFL_CLS=1` 在同一时钟沿重合（904 ns）时，DUT 按题面清除条件优先输出 `INT_B=1`（高电平撤除中断），参考 RTL 则把溢出分支写在清除之前而保持 `INT_B=0`。项目如实保留两套波形与日志，标明设计采用的规范约定，不篡改参考模型。

---

## 五、四题 ICsprout55 55 nm 综合结果汇总

四题统一通过 `scripts/asic.sh` 在 **ICsprout55 v2（55 nm, 9T SVT, TT 1.20 V / 25 °C）** 下完成逻辑综合与最大延迟预算检查：

| 实验 | 顶层模块 | 目标周期 | 标准单元数 | 触发器数量 | 总单元面积 (µm²) | 时序面积占比 | 预算最差裕量 (ns) |
| :---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 04 | `TIMER` | 20 ns | 58 | 10 (`DFFRNQ`) | 198.00 | 45.45% | +14.62 (MET) |
| 05 | `SEQ_DETECTOR` | 50 ns | 47 | 8 (`6 RNQ + 2 SNQ`) | 185.04 | 38.52% | +43.72 (MET) |
| 06 | `FIFO` | 50 ns | 90 | 47 (`15 RNQ + 32 EDFF`) | 623.52 | 71.54% | +47.38 (MET) |
| 07 | `APB_BUS` | 40 ns | 340 | 97 (`65 RNQ + 32 SNQ`) | 1,580.04 | 54.52% | +33.85 (MET) |

从资源分布中可以直观观察到硬件面积的主导因素：`FIFO` 仅 4 字节存储（32 个 `EDFFQX1`）就占了整模块面积的近一半（311.04 / 623.52 µm²），而 `APB_BUS` 的 32 位 `period`/`count`/`control` 寄存器与 32 位比较器占据了绝大部分单元开销。

> [!note]
> **Ref:** [实验 04](../courses/04-timer.md) | [实验 05](../courses/05-sequence.md) | [实验 06](../courses/06-fifo.md) | [实验 07](../courses/07-apb.md) | [公共综合与比对脚本](../../scripts/rtl.sh)
