# 实验进度

运行证据按题号放在本机 `build/labXX/`。各题的完成条件见[任务书](README.md#trails)。十题均已完成仿真和逻辑综合，08、09 已完成综合后 STA 和门级复验。下列勾选项记录已完成的工程步骤，保留的规格分歧和实物待办单列。

- [x] lab01 四码自检和模块综合，见 `lab01/sim.log`、`utilization.rpt`、`synth.dcp`
- [x] lab01 补记 Vivado 工程与约束适配、综合原理图分析
- [x] lab02 像素核完整帧自检和模块综合，见 `lab02/sim.log`、`clocks.rpt`、`synth.dcp`
- [x] lab02 按课件双时钟接线完成领航者板级 BD 与综合，上板可选
- [x] lab03 米联客 BD、ACK/NACK 与缩小视频帧 XSim 和顶层综合
- [x] lab04 [TIMER 实现、差分复跑与综合](docs/04-timer.md#本机复现)，原采样失配保留，调整后通过
- [x] lab05 [序列检测](docs/05-sequence.md#本机复现)，课程采样复跑和综合完成，定向无效拍有参考差异
- [x] lab06 [FIFO](docs/06-fifo.md#本机复现)，原序列、队列模型和综合完成
- [x] lab07 [APB](docs/07-apb.md#本机复现)，读回、差分、短周期测试和综合完成
- [ ] lab07 保留中断相位与清除优先级分歧，待课程方确认
- [x] lab08 [I²C 含 IO 顶层](docs/08-i2c.md#本机复现与时序迭代)，SKY130 SDA 外部 20 pF，故障注入、覆盖补测、STA 和门级回归完成
- [x] lab09 [两级 CPU](docs/09-cpu.md#本机复现与时序迭代)，Golden 比对、覆盖、STA 收敛和门级回归完成
- [x] lab10 [MAC16](docs/10-mac16.md#切换时刻的规格冲突)，完成综合，三种题设组合及两项补充测试均收齐六组，见 `lab10/sim.log`
- [ ] lab03 米联客 MZ702P 上板（暂缓）

本机 `course-report/INDEX.md` 索引十份大纲、插图、源文件快照和运行证据。分题与合并 Word 文档留待 Windows 排版。
