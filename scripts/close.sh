#!/usr/bin/env bash
# Called in build/labXX after mapping. Keep the unmodified netlist for comparison.
set -euo pipefail
sta=$1
analyze() {
    NETLIST=$1.v "$sta" -no_init -exit ../../scripts/timing.tcl >"$1.rpt" 2>&1
    awk '
        /^Path Group:/ {group=$3}
        /^Path Type:/ {kind=$3}
        /slack \(/ {
            if (!seen[group,kind]++) { print group,kind,$1; count++ }
        }
        END {if (count < 4) exit 1}
    ' "$1.rpt"
    if grep -E '^(Error|Warning):' "$1.rpt"; then exit 1; fi
}
analyze mapped
if [[ $LAB == lab08 ]]; then
    SLOW_INPUT=1 PAD_LOAD=1 NETLIST=mapped.v "$sta" -no_init -exit ../../scripts/timing.tcl >io-20pf.rpt 2>&1
    grep -m 1 'slack (VIOLATED)' io-20pf.rpt
fi
yosys -q -p "read_liberty -lib ../nangate.lib; read_verilog mapped.v; hierarchy -top $DESIGN; write_json base.json"
previous=base
for stage in tree hold1 hold2 hold3; do
    python3 ../../scripts/buffer.py "$stage" "$previous.json" "$previous.rpt"
    yosys -Q -l "$stage.log" -q -p "read_json $stage.json; check -mapped -assert; stat -liberty ../nangate.lib; write_verilog -simple-lhs -noattr -noexpr -nohex -nodec $stage.v"
    analyze "$stage"
    previous=$stage
    if ! grep -q 'slack (VIOLATED)' "$stage.rpt"; then break; fi
done
if grep 'VIOLATED' "$previous.rpt"; then exit 1; fi
cp "$previous.v" closed.v
cp "$previous.rpt" sta.rpt
cp "$previous.log" closed.log
if [[ $LAB == lab08 ]]; then
    SLOW_INPUT=1 NETLIST=closed.v "$sta" -no_init -exit ../../scripts/timing.tcl >slow-input.rpt 2>&1
fi
