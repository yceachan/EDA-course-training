#!/usr/bin/env bash
# Run in build/labXX. Repair hold on FF, then evaluate one fixed netlist at all corners.
set -euo pipefail
sta=$1
[[ $CORE_LIB == *_tt.lib && ( -z $IO_LIB || $IO_LIB == *_tt.lib ) ]] || {
    echo "Expected matching *_tt.lib, *_ss.lib and *_ff.lib families" >&2; exit 1;
}
analyze() {
    local net=$1 corner=$2 report=$3 core=${CORE_LIB%_tt.lib}_$2.lib io=""
    if [[ -n $IO_LIB ]]; then io=${IO_LIB%_tt.lib}_$corner.lib; fi
    echo "$net $corner $core $io"
    CORNER="$corner" CORE_LIB="$core" IO_LIB="$io" NETLIST="$net.v" "$sta" -no_init -exit ../../scripts/timing.tcl >"$report" 2>&1 || {
        tail -20 "$report" >&2; exit 1;
    }
    if grep -E '^(Error|Warning)(:| )' "$report"; then exit 1; fi
    awk '
        /^Path Group:/ {group=$3}
        /^Path Type:/ {kind=$3}
        /slack \(/ && !seen[group,kind]++ {print group,kind,$1}
        END {
            for (i in seen) {
                split(i,a,SUBSEP)
                if (a[1]=="clk" || a[1]=="CLK" || a[1]=="asynchronous") n++
            }
            if (n!=4) exit 1
        }
    ' "$report"
}
analyze mapped tt mapped.rpt
yosys -q -p "read_liberty -lib $CORE_LIB; ${IO_LIB:+read_liberty -lib $IO_LIB;} read_verilog mapped.v; hierarchy -top $DESIGN; write_json base.json"
previous=base
for stage in tree hold1 hold2 hold3; do
    python3 ../../scripts/buffer.py "$stage" "$previous.json" "$previous-ff.rpt"
    yosys -Q -l "$stage.log" -q -p "read_json $stage.json; check -mapped -assert; stat -liberty $CORE_LIB ${IO_LIB:+-liberty $IO_LIB}; write_verilog -simple-lhs -noattr -noexpr -nohex -nodec $stage.v"
    analyze "$stage" ff "$stage-ff.rpt"
    previous=$stage
    if ! grep -q '^min_delay/hold' "$stage-ff.rpt"; then break; fi
done
cp "$previous.v" closed.v
cp "$previous.log" closed.log
sha256sum closed.v
failed=0
for c in tt ss ff; do
    analyze closed "$c" "sta-$c.rpt"
    if grep -q 'VIOLATED' "sta-$c.rpt"; then
        echo "$c failed, see sta-$c.rpt"
        grep -m 1 'VIOLATED' "sta-$c.rpt"
        failed=3
    fi
done
exit "$failed"
