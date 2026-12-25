#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
lab=${1:?usage: asic.sh lab04 TIMER}
top=${2:?missing RTL top}
mkdir -p "build/$lab"
yosys -l "build/$lab/synth.log" -p "
  read_verilog -sv codebase/$lab/rtl/*.v
  hierarchy -check -top $top
  synth -top $top -flatten -noabc
  dfflibmap -liberty build/nangate.lib
  abc -liberty build/nangate.lib
  clean
  read_liberty -lib build/nangate.lib
  check -mapped -assert
  stat -liberty build/nangate.lib
  write_verilog -noattr -noexpr build/$lab/mapped.v
"
