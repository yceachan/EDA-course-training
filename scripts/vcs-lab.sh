#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export LAB=$1
python3 scripts/course-sim.py
if [[ -n ${STA:-} ]]; then sta=$(realpath "$STA"); else sta=sta; fi
exec > >(tee "build/$LAB/run.log") 2>&1
set -x
case "$LAB" in
    lab08)
        export DESIGN=i2c_slave
        rtl="course/src/*.v"
        (cd build/lab08/course/sim
         defs=(reset_test rw_test rst_err_test mismatch_test reg_addr_err_test fsm_err_{1..5}_test)
         iverilog -g2012 -s i2c_tb "${defs[@]/#/-D}" -o sim -f file_list
         vvp sim | tee ../../sim.log
         grep -Eq 'right result: +118$' ../../sim.log
         grep -Eq 'error result: +0$' ../../sim.log
         mv ../wave.vcd ../../wave.vcd
         iverilog -g2012 -s i2c_tb -DDIRECTED -I../../../../codebase/lab08 -o directed -f file_list
         vvp directed | tee ../../directed.log
         grep -Eq 'right result: +3$' ../../directed.log
         mv ../wave.vcd ../../directed.vcd)
        ;;
    lab09)
        export DESIGN=TWO_STAGE_CPU
        rtl="-Icourse course/TWO_STAGE_CPU.v"
        (cd build/lab09/course
         iverilog -g2012 -DWAVES_VCD -s SIM -o sim TWO_STAGE_CPU.v G_TWO_STAGE_CPU.v FAKE_CPU.v MONITOR.v SIM.v
         vvp sim | tee ../sim.log
         grep -q 'Test Pass' ../sim.log
         test "$(grep -c ' OK ' ../sim.log)" = 24
         mv test_two_stage_cpu.vcd ../wave.vcd)
        ;;
    *) exit 2;;
esac
cd "build/$LAB"
yosys -l synth.log -p "
    read_verilog -sv $rtl
    hierarchy -check -top $DESIGN
    proc; opt; show -format svg -prefix rtl $DESIGN
    synth -flatten -top $DESIGN -noabc
    dfflibmap -liberty ../nangate.lib
    abc -liberty ../nangate.lib
    clean
    read_liberty -lib ../nangate.lib
    delete t:\$scopeinfo
    check -mapped -assert
    stat -liberty ../nangate.lib
    clean -purge
    splitnets
    write_verilog -simple-lhs -noattr -noexpr -nohex -nodec mapped.v
"
bash ../../scripts/close.sh "$sta"
yosys -q -p 'read_liberty -ignore_miss_func ../nangate.lib; write_verilog -noattr cells.v'
if [[ $LAB == lab08 ]]; then
    cd course/sim
    iverilog -g2012 -s i2c_tb -Dreset_test -Drw_test -DGATE -DDIRECTED -I../../../../codebase/lab08 \
        -o gate ../../cells.v ../../closed.v ../tb/i2c_tb.v
    vvp gate | tee ../../gate.log
    grep -Eq 'right result: +111$' ../../gate.log
    grep -Eq 'error result: +0$' ../../gate.log
    mv ../wave.vcd ../../gate.vcd
else
    cd course
    iverilog -g2012 -s SIM -o gate ../cells.v ../closed.v G_TWO_STAGE_CPU.v FAKE_CPU.v MONITOR.v SIM_gate.v
    vvp gate | tee ../gate.log
    grep -q 'Test Pass' ../gate.log
    test "$(grep -c ' OK ' ../gate.log)" = 24
fi
