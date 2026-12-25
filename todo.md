# 实验进度

运行证据按题号放在本机 `build/labXX/`。各题的完成条件见[任务书](README.md#trails)。任务书已按课程资料复核，开始按下列进度实施。

- [x] lab01 四码自检和模块综合，见 `lab01/sim.log`、`utilization.rpt`、`synth.dcp`
- [x] lab01 补记 Vivado 工程与约束适配、综合原理图分析
- [x] lab02 像素核完整帧自检和模块综合，见 `lab02/sim.log`、`clocks.rpt`、`synth.dcp`
- [x] lab02 按课件双时钟接线完成领航者板级 BD 与综合，上板可选
- [x] lab03 米联客 BD、ACK/NACK 与缩小视频帧 XSim 和顶层综合
- [ ] lab05～07 按[参考实现与独立比对](docs/frontend.md#参考实现与独立比对)提取参考 RTL、接入原验证平台，分别记录规格检查和差分结果
- [x] lab04 [TIMER 实现、差分复跑与综合](docs/04-timer.md#本机复现)，原采样失配保留，调整后通过
- [ ] lab05 实现、自检及综合
- [ ] lab06 实现、自检及综合
- [ ] lab07 实现、自检及综合
- [ ] lab08 移植原用例，完成自检、覆盖分析、综合与 STA
- [ ] lab09 使用配套 SIM 和 G_TWO_STAGE_CPU，完成仿真、覆盖分析、综合与 STA
- [ ] lab10 固定模式验证与综合，混合模式判分待确认，见[切换时刻](docs/10-mac16.md#切换时刻的规格冲突)
- [ ] lab03 米联客 MZ702P 上板（暂缓）

报告素材按题号保存在本机 `course-report/labN/`，01～04 已整理写作大纲、插图、源文件和运行证据。
