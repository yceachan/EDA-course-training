# 02 · 领航者 HDMI 彩带

> 依据第 3 章《基于IP核调用的color_bar设计流程》和《color_bar.docx》。保留课程的 Block Design 和双时钟接线，按领航者修改器件、系统输入频率和引脚。

在正点原子领航者底板和 Zynq-7010 核心板上生成 720p 彩带。先用像素坐标验证图案，再把时序发生器接入发送 IP，区分图案错误、颜色接错和时钟错误。

## 像素发生器

课程示例的 clk、rgb_out 在本项目对应 pix_clk、rgb。像素核 `color_bar`，输入 `pix_clk` 和低有效复位 `rst_n`，输出 `rgb[23:0]`（从高到低 R、G、B）、`de`、`hs`、`vs`。以有效区左上角为 (0,0)，每拍一个像素。行末清零横坐标并推进纵坐标，帧末回到原点。

| 方向 | 有效 | 前肩 | 正同步 | 后肩 | 合计 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 水平（像素） | 1280 | 110 | 40 | 220 | 1650 |
| 垂直（行） | 720 | 5 | 5 | 20 | 750 |

标称像素时钟 74.25 MHz。有效区从左到右为白、黄、青、绿、品红、红、蓝、黑，每条 160 像素，各分量取 00 或 FF。消隐区令 DE 和 RGB 为零。给同步信号和颜色数据相同的流水延迟。

## 领航者发送链路

1. 在 Vivado 为 `xc7z010clg400-1` 建工程，加入课程 `vivado-library-master.zip` 解压后的 IP 仓库。新建 Block Design，加入 Clocking Wizard、RGB to DVI 及像素核。原板输入 100 MHz，领航者从 50 MHz 的 `sys_clk` 请求 74.25 MHz 像素时钟和 371.25 MHz 串行时钟。核对实际输出的 1:5 关系，记录实际频率和按每帧 1,237,500 拍计算的刷新率。
2. 建立板级顶层，把 `sys_rst_n` 和时钟锁定条件接入复位逻辑，在像素域同步释放复位。在 Digilent `rgb2dvi 1.4` 关闭 Reset active high 和 Generate SerialClk，连接低有效复位、PixelClk、SerialClk、DE、HS、VS。该版 IP 的 `vid_pData` 从高到低接 **R、B、G**，核对 `src/rgb2dvi.vhd` 的通道赋值。
3. 导出 TMDS 差分时钟及三对数据，端口名与 [系统约束](../../constraints/navigator-7010/system.xdc) 和 [发送约束](../../constraints/navigator-7010/hdmi-tx.xdc) 一致。只在独立像素模块综合时使用 [像素时钟约束](../../constraints/lab02.xdc)。板级工程由时钟 IP 派生时钟。
4. 执行 Validate Design，保留 BD 图和时钟参数。生成 IP 输出文件和顶层 wrapper，运行综合。核对 IP 综合结果以及顶层的时钟、LUT、FF、串化和差分输出资源。

## 验收

至少检查一整帧和下一帧首像素。计数应得到 921,600 个有效像素、每行 40 拍 HS 和每帧 5 行 VS。截取 x=159→160、1279→1280 和帧回绕处的波形，解释 DE 与 RGB 的对应关系。

板级综合完成后可选上板。完成实现，核对引脚、DRC 与时序后生成位流，通过 JTAG 下载到 **7010**，接显示器检查锁定、色序和边界。记录实际器件与显示模式，注明是否完成实测。

## 工程复现

在仓库根执行 `bash scripts/video.sh lab02` 重建工程并综合，再执行 `bash scripts/video-sim.sh lab02` 仿真生成的 BD。两步使用课程原包，结果在 `build/lab02/`。查看 board.log、board.rpt、board-clocks.rpt、board.dcp 和 link.log。

板级综合为 196 LUT、157 寄存器。时钟向导实际生成 74.21875 和 371.09375 MHz，XSim 一行测得 1650 个 TMDS 时钟上升沿和 8250 个串行时钟上升沿。BD 41-1348 提示发送器串行域的异步复位连接，保留到上板前核查。
