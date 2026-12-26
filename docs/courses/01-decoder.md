# 01 · 2–4 译码器

> 依据第 3 章《基于Vivado的decoder2_4开发流程》和《module decoder2_4.docx》。原流程使用 XC7Z035FFG676-2，本项目将独立逻辑核综合到领航者 7010。

用一张四行真值表走通 Vivado 的源文件管理、行为仿真、RTL 展开和逻辑综合。最终要能从综合原理图指出，每个输出依赖哪两个输入。

## 设计与自检

建立 `decoder2_4`，输入 `in[1:0]`，输出 `out[3:0]`，纯组合、高有效。输入从 0 到 3 时，输出依次为 0001、0010、0100、1000。用完整赋值的组合过程或连续赋值实现。

项目自检示例按 0、3、1、2 的顺序激励，待组合逻辑稳定后，与独立参考值 `4'b0001 << in` 逐项比较。用四态比较捕获 X 和 Z，输出失败时的输入和实际码字。

从仓库根目录进入已加载 Vivado 环境的 Bash，复用同一套自检在 XSim 中检查四个码字。

```bash
mkdir -p build/lab01/xsim
(
    cd build/lab01/xsim
    xvlog -sv ../../../codebase/lab01/rtl/decoder2_4.v ../../../codebase/lab01/tb/tb.sv
    xelab tb -s decoder_test
    xsim decoder_test -runall | tee decoder.log
    grep -q '^PASS 4 codes' decoder.log
)
```

## 综合验收

在 Vivado 中区分 Design Sources、Simulation Sources 与 Constraints，确认工程顶层和目标器件。对照原流程的 XDC，逐项说明输入开关和输出 LED 在原板的绑定。移植时按实际封装和端口重新核对，保留源清单和关键 Messages。

按 README 的 Vivado 命令做模块级综合，打开 `synth.dcp` 的 Schematic，追踪 `out[2]` 对应的布尔条件。列出 LUT、触发器和锁存器数量，解释综合器如何实现互斥输出。若出现存储单元，回到分支赋值检查遗漏。

本题为无时钟组合电路，模块级综合保留四路逻辑输出，省去封装绑定。板级练习可用[领航者按键与 LED 约束](../../constraints/navigator-7010/key-led.xdc)核对封装，先明确 wrapper 内 key、led 与 in、out 的映射。领航者底板的两个 PL LED 只能同时展示其中两路，功能验收以完整四位波形为准。
