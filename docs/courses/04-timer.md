# 04 · 分秒定时器

> 依据《1、TIMER.pdf》第 3～4 页、图 0.4.1 和《timer等参考.docx》第一题。按[参考实现与独立比对](../frontend-workflow.md#参考实现与独立比对)交付 `TIMER.v`、验证平台和综合脚本。

## 启动与终值

顶层 `TIMER`，`SYSCLK` 上升沿工作，每拍代表一秒。`RST_B` 低有效异步清零，每次启动前复位。目标 `TIME_MIN[2:0]`、`TIME_SEC[5:0]` 从单拍 `START` 有效起保持至到时。输出 `MINUTE[2:0]`、`SECOND[5:0]` 和单拍 `TIME_UP`。

按原图给出 3 分 48 秒的目标。启动脉冲覆盖的上升沿计入第 1 秒。秒从 59 回到 0 时分钟进位，第 228 个计数沿后显示 3:48，TIME_UP 拉高一拍，分秒保持到复位。目标为 0:00 时 TIME_UP 与 START 同时有效，分秒保持零。

## 验证与综合

由 FAKE_CPU 产生复位、目标值和启动脉冲。MONITOR 同时观察 DUT 与 TIMER_GOLDEN 的三个输出。保留原图两例的启动窗口和到时窗口，尤其要检查零目标在 START 有效期间的响应。补测 0:01、0:59→1:00，以及运行中异步复位，记录首次计数、进位、脉宽和停表结果。

对照综合网表追踪秒进位、终值比较和保持使能。分开记录一拍一秒的功能定义、仿真时间缩放和参考脚本的综合周期，解释三者分别用于判断什么。

## 本机复现

在仓库根目录执行。第一条只依赖公开的 [DUT](../../codebase/lab04/rtl/TIMER.v) 和 [规格测试](../../codebase/lab04/tb/tb.sv)。完整流程还需 Graphviz、README 中的标准单元库和本地 `materials/In-Practice/EDA技术复习内容/timer等参考.docx`。

```bash
bash scripts/sim.sh lab04
bash codebase/lab04/run.sh
```

[完整脚本](../../codebase/lab04/run.sh)将命令和工具输出保存在 `build/lab04/run.log`。[提取脚本](../../codebase/lab04/prepare.py)取第一题设计段，改名为 TIMER_GOLDEN，并让单位延迟沿用原平台的时间单位。仿真选择 sim 顶层，附加的 trace 仅观察信号。单独的 testcase 与 sim 内已有用例共用驱动，故不同时启动。

| 本地证据 | 检查对象 | 本次结果 |
| --- | --- | --- |
| raw.log、raw.vcd | 原平台 1:02、0:00，原采样点 | 失败，两个采样点失配 |
| aligned.log、aligned.vcd | 同一激励，延后监视器读取时间 | 复位释放期间采样 89 次，错误标志为 0 |
| spec.log、wave.vcd | 单拍 START，按经过的拍数独立算分秒，同时检查 DUT 和参考输出 | 802 次检查通过，含最大目标 7:59 和异步复位 |
| lint.log、timer.svg | 编码检查与 RTL 展开原理图 | Verilator 检查通过 |

### 两次采样差异

课程仿真时钟每 4 个时间单位走一拍。在 t=2 首个上升沿，原监视器读到尚未初始化的寄存器。此时 DUT 在复位期间把 TIME_UP 拉低，参考输出仍为 X。第二次失配更能看清事件顺序。用 GTKWave 打开 raw.vcd，展开 sim 下的 RST_B、SYSCLK、MINUTE、SECOND 和参考侧 minute、second。

- t=313 异步复位有效，DUT 分秒清零，参考模型安排在一个时间单位后更新。
- t=314 时钟上升沿，原监视器先读到了参考侧的 1:02。随后延迟的非阻塞赋值生效，参考侧也归零。
- 延迟 1.5 个时间单位采样后，两侧均已稳定。保留原错误记录和调整后的对照结果。

原 FAKE_CPU 的 START 跨两个上升沿。规格测试另用下降沿驱动单拍 START，将每个计数沿视为功能上的一秒。以 1:00 为例，第 60 沿后秒清零、分进位，组合比较立即使 TIME_UP 有效。下一沿撤销运行状态，计数器保持终值。零目标则在启动时直接命中。

### 综合结果

在 timer.svg 追踪秒等于 59 的进位条件，以及由运行状态和终值比较控制的寄存器使能。ICsprout55 SVT 映射得到 10 个 DFFRNQX1_9TSVT，秒占 6 位，分占 3 位，运行状态占 1 位。TIME_UP 走组合路径。

[时序预算](../../codebase/lab04/timer.sdc)沿用参考脚本的 20 ns 周期及 I/O 延迟，将输出负载从 fF 换算为 pF。综合后用 OpenSTA 读取该预算，见[映射与最大延迟结果](../frontend-workflow.md#约束到网表)。
