#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/lab10
exec > >(tee build/lab10/run.log) 2>&1
set -x
verilator --lint-only -Wall --top-module mac16 codebase/lab10/rtl/mac16.v | tee build/lab10/lint.log
bash scripts/sim.sh lab10
yosys -ql build/lab10/schematic.log -p 'read_verilog codebase/lab10/rtl/mac16.v; hierarchy -top mac16; proc; opt; show -format svg -prefix build/lab10/rtl'
bash scripts/asic.sh lab10 mac16
