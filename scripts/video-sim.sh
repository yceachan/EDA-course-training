#!/usr/bin/env bash
set -eo pipefail
cd "$(dirname "$0")/.."
lab=$1
root=$PWD
if ! command -v xvlog >/dev/null; then source ~/.local/share/amd-2026.1/settings64.sh; fi
cd build/"$lab"
bd=board/video.gen/sources_1/bd/video_bd
ip=$bd/ip
src=../video-ip/vivado-library-master/ip/rgb2dvi/src
xvhdl "$src"/{DVI_Constants,SyncAsync,SyncAsyncReset,ClockGen,OutputSERDES,TMDS_Encoder,rgb2dvi}.vhd "$ip"/video_bd_tx_0/sim/*.vhd
if [[ $lab == lab03 ]]; then
    # Shorten the power-up delay and I2C prescaler only in simulation copies.
    sed "s/32'H00FFFF00/32'd16/" "$ip"/video_bd_delay_0/sim/*.v > delay.v
    sed "s/16'H01F3/16'd8/" "$ip"/video_bd_cfg_0/sim/*.v > cfg.v
    xvlog vendor/*.v cfg.v delay.v
else
    xvlog "$root"/codebase/lab02/{rtl,vivado}/*.v "$ip"/video_bd_gen_0/sim/*.v
fi
xvlog "$ip"/video_bd_pll_0/*.v "$bd/sim/video_bd.v" "$XILINX_VIVADO/data/verilog/src/glbl.v"
xvlog -sv "$root/codebase/$lab/vivado/video_tb.sv"
xelab -debug typical -L unisims_ver -L unisim -L secureip video_tb glbl -s link_test
xsim link_test -tclbatch "$root/scripts/link.tcl" | tee link.log
grep -q '^PASS' link.log
if [[ $lab == lab03 ]]; then
    mv link.vcd ack.vcd
    xsim link_test -testplusarg NACK -tclbatch "$root/scripts/link.tcl" | tee nack.log
    grep -q '^PASS' nack.log
    mv link.vcd nack.vcd
fi
