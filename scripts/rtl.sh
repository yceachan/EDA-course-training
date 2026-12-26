#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
case "$1" in
    lab05) top=SEQ_DETECTOR; sim=Sim;;
    lab06) top=FIFO; sim=sim;;
    lab07) top=APB_BUS; sim=sim;;
    *) echo "usage: bash scripts/rtl.sh lab05|lab06|lab07" >&2; exit 1;;
esac
lab=$1
python3 scripts/course-rtl.py
exec > >(tee "build/$lab/run.log") 2>&1
set -x
(
    cd "build/$lab"
    src="../../codebase/$lab"
    rtl="$src/rtl/$top.v"
    verilator --lint-only -Wall --top-module "$top" "$rtl" | tee lint.log
    for test in course sampled; do
        files=(ref/gold.v "ref/$test.v" "$rtl")
        if [[ $lab == lab07 && $test == sampled ]]; then files+=("$src/tb/monitor.sv"); fi
        iverilog -g2012 -s "$sim" -o "$test" "${files[@]}"
        timeout 10 vvp "$test" | tee "$test.log"
    done
    if [[ $lab == lab07 ]]; then
        grep -q 'reads=2 irq_checks=' sampled.log
    else
        grep -Ei 'test +pass' sampled.log
    fi
    iverilog -g2012 -DCOURSE -s tb -o spec ref/gold.v "$rtl" "$src/tb/tb.sv"
    vvp spec | tee spec.log
    yosys -l schematic.log -p "read_verilog $rtl; hierarchy -top $top; proc; opt; show -format svg -prefix rtl $top"
)
bash scripts/asic.sh "$lab" "$top"
