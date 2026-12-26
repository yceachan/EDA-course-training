#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/lab10

source scripts/sta.sh

if [[ -z ${CORE_LIB:-} && ! -f build/ics55/lvt_tt.lib ]]; then
    bash scripts/fetch-ics55.sh
fi
export LAB=lab10 DESIGN=mac16 IO_LIB=""
CORE_LIB=$(realpath -e "${CORE_LIB:-build/ics55/lvt_tt.lib}")
export CORE_LIB
vt=${CORE_LIB##*/}
vt=${vt%%_*}
icg=CKGTX4_9T${vt^^}

exec > >(tee build/lab10/run.log) 2>&1
set -x

verilator --lint-only -Wall --top-module mac16 codebase/lab10/rtl/mac16.v | tee build/lab10/lint.log
bash scripts/sim.sh lab10

cd build/lab10
yosys -ql schematic.log -p 'read_verilog -sv ../../codebase/lab10/rtl/mac16.v; hierarchy -top mac16; proc; opt; show -format svg -prefix rtl'
# ABC uses the TT library. Buffer input loads and size for 260 ps of combinational
# delay to leave room for register delays, uncertainty and SS slowdown.
yosys -l synth.log -p "
    read_verilog -sv ../../codebase/lab10/rtl/mac16.v
    hierarchy -check -top $DESIGN
    synth -flatten -top $DESIGN -noabc
    clockgate -pos $icg E:CK:Q -tie_lo TE -min_net_size 4
    dfflibmap -liberty $CORE_LIB
    abc -D 450 -liberty $CORE_LIB -script +strash;ifraig;scorr;dc2;dretime;strash;&get,-n;&dch,-f;&nf,-D,450;&put;buffer,-p,-S,30;upsize,-D,260;stime
    clean
    read_liberty -lib $CORE_LIB
    check -mapped -assert
    stat -liberty $CORE_LIB
    clean -purge
    splitnets
    write_verilog -simple-lhs -noattr -noexpr -nohex -nodec mapped.v
"

status=0
bash ../../scripts/close.sh "$sta" | tee closure.log || status=$?
# Exit 3 denotes measured timing violations. Keep collecting functional and power evidence.
if (( status != 0 && status != 3 )); then exit "$status"; fi
yosys -q -p "read_liberty -ignore_miss_func $CORE_LIB; write_verilog -noattr cells.v"
iverilog -g2012 -DGATE -DICG_CELL="$icg" -s tb -o gate cells.v closed.v \
    ../../codebase/lab10/tb/icg.v ../../codebase/lab10/tb/tb.sv
vvp gate | tee gate.log
test "$(grep -c '^Simulation Passed$' gate.log)" = 6

export NETLIST=closed.v SDC=../../codebase/lab10/timing.sdc
printf 'case\tbegin_ps\tend_ps\ttotal_uW\n' > power.tsv
for scenario in 0 1 2; do
    read -r _ _ BEGIN_PS END_PS < <(grep "^WINDOW $scenario " gate.log)
    report=power-$scenario.rpt
    BEGIN_PS=$BEGIN_PS END_PS=$END_PS "$sta" -no_init -exit ../../scripts/power.tcl >"$report" 2>&1
    if grep -E '^(Error|Warning)(:| )' "$report"; then exit 1; fi
    grep -Eq '^vcd +[1-9][0-9]*$' "$report"
    grep -Eq '^unannotated +0$' "$report"
    total=$(awk '/^Total / && $5+0>0 {printf "%.4f", $5*1e6; found=1} END {exit !found}' "$report")
    printf '%s\t%s\t%s\t%s\n' "$scenario" "$BEGIN_PS" "$END_PS" "$total" >> power.tsv
done
cat power.tsv
awk 'NR > 1 && $4 > 2000 {
    print "Case " $1 " exceeds 2000 uW: " $4 " uW" > "/dev/stderr"
    failed=1
} END {exit failed}' power.tsv || status=3
exit "$status"
