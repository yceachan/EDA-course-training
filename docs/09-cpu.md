# 09 · 两级流水 CPU 对照验证

> 第 4 章《two_stage_cpu…简单流程》首张 Makefile 截图列出了 DUT、G_TWO_STAGE_CPU、FAKE_CPU、MONITOR 和 SIM。与之匹配的是课程包内的 `TWO_STAGE_CPU_TB.zip`。按 [Fedora 仿真与覆盖率流程](frontend.md#仿真与覆盖率)运行。

## 工程版本

使用同一子包内的 `cpu_defs.vh`、`TWO_STAGE_CPU.v`、`G_TWO_STAGE_CPU.v`、`FAKE_CPU.v`、`MONITOR.v` 和 `SIM.v`。`SIM` 包含 `tp_0.v`，编译时保留包含路径及宏定义。外层 `two_stage_cpu.v` 与 `tb_two_stage_cpu.v` 是另一套 16 操作码示例。两套设计顶层同名，指令 1 在外层为 ADD，在配套验证工程中为 DIV，分别维护源清单。

## 从发射到回读

按 `cpu_defs.vh` 解读 4 位 OP_CODE，地址和数据均为 8 位。第 n 个 CLK 上升沿锁存 ADDR、OP_CODE、RA1、RA2，第 n+1 个沿执行并更新 DA1。对齐同一条指令的发射与提交，记录复位、激励结束及流水排空。

| 操作码 | 操作 | 监视重点 |
| --- | --- | --- |
| 0 | NOP | DA1 保持 |
| 1、2 | DIV、MUL | 除零返回 0xFF，乘积保留低 8 位 |
| 3～6 | ADD、SUB、AND、OR | 结果写入指定地址并更新 DA1 |
| 7 | READ | 回读先前运算写入的地址 |

先运行 `tp_0.v`，由 FAKE_CPU 同时驱动 DUT 和课程提供的 G_TWO_STAGE_CPU，MONITOR 比较 DA1 与 G_DA1。选择一次运算及随后的 READ，标出操作数、地址、两侧提交值和错误计数。补测除零与乘积截断，确认最后一条指令也经过比较。

## 结果与实现

核对实际 Makefile 和流程截图的差异。子包提供 Icarus 目标，检查波形宏和仿真结束条件。课件截图启用了 line、cond、branch、tgl，需另行采集覆盖报告。将未命中位置与测试序列对应，说明指令执行次数和 RTL 覆盖率各自回答的问题。

项目另用 Yosys 综合同版 TWO_STAGE_CPU，带上头文件搜索路径，仅加入设计源。检查 256 × 8 存储器展开、乘除法逻辑和回写选择器，解释主要的面积开销。
