#!/usr/bin/env bash
# Run from any directory. The differential tests require the course handout.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/lab04
exec > >(tee build/lab04/run.log) 2>&1
set -x
python3 codebase/lab04/prepare.py
(
    cd build/lab04
    src=../../codebase/lab04
    rtl="$src/rtl/TIMER.v"
    iverilog -V 2>&1 | sed -n '1p'
    verilator --lint-only -Wall --top-module TIMER "$rtl" | tee lint.log
    # The original bench uses $finish even on mismatch. Keep the raw verdict.
    for bench in raw aligned; do
        iverilog -g2012 -Wall -s sim -s trace -o "$bench" "$rtl" \
            ref/TIMER_GOLDEN.v "ref/$bench.v" "$src/tb/trace.sv"
        vvp "./$bench" | tee "$bench.log"
        mv course.vcd "$bench.vcd"
    done
    grep -Eq 'Test +Pass' aligned.log
    grep -Eq 'active samples=[1-9][0-9]* monitor_error=0' aligned.log
    iverilog -g2012 -Wall -DCOURSE -s tb -o spec "$rtl" ref/TIMER_GOLDEN.v "$src/tb/tb.sv"
    vvp ./spec | tee spec.log
    yosys -l schematic.log -p "read_verilog $rtl; hierarchy -top TIMER; proc; opt; show -format svg -prefix timer TIMER"
)
bash scripts/asic.sh lab04 TIMER
