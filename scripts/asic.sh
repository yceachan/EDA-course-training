#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
lab=${1:?usage: asic.sh lab04 TIMER}
top=${2:?missing RTL top}
if [[ -z ${CORE_LIB:-} && ! -f build/ics55/svt_tt.lib ]]; then
    bash scripts/fetch-ics55.sh
fi
lib=${CORE_LIB:-build/ics55/svt_tt.lib}
mkdir -p "build/$lab"
yosys -l "build/$lab/synth.log" -p "
  read_verilog -sv codebase/$lab/rtl/*.v
  hierarchy -check -top $top
  synth -top $top -flatten -noabc
  dfflibmap -liberty $lib
  abc -liberty $lib
  clean
  read_liberty -lib $lib
  check -mapped -assert
  stat -liberty $lib
  write_verilog -noattr -noexpr build/$lab/mapped.v
"
# Apply the handout interface budgets to the mapped design.
source scripts/sta.sh
export CORE_LIB=$(realpath "$lib")
export DESIGN=$top
export SDC=$(realpath codebase/"$lab"/*.sdc)
(
    cd "build/$lab"
    "$sta" -no_init -exit ../../scripts/budget.tcl > budget.rpt 2>&1
    grep 'slack (' budget.rpt
    if grep -E '^(Error|Warning):|VIOLATED' budget.rpt; then exit 1; fi
)
