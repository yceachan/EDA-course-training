#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export LAB=$1
python3 scripts/course-sim.py
source scripts/sta.sh
if [[ -z ${CORE_LIB:-} ]]; then
    bash scripts/fetch-ics55.sh >/dev/null
fi
exec > >(tee "build/$LAB/run.log") 2>&1
set -x
export IO_LIB=${IO_LIB:-}
check_io=""
case "$LAB" in
    lab08)
        export DESIGN=i2c_chip CORE_LIB=${CORE_LIB:-../ics55/svt_tt.lib}
        abc_delay=20000
        IO_LIB=${IO_LIB:-../ics55/io_tt.lib}
        check_io="select -assert-count 3 t:PDISDU; select -assert-count 1 t:PDBSDU"
        rtl="course/src/*.v ../../codebase/lab08/rtl/i2c_chip.v"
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
        IO_LIB=""
        export DESIGN=TWO_STAGE_CPU CORE_LIB=${CORE_LIB:-../ics55/svt_tt.lib}
        abc_delay=10000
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
    ${IO_LIB:+read_liberty -lib $IO_LIB;}
    read_verilog -sv $rtl
    hierarchy -check -top $DESIGN
    proc; opt; show -format svg -prefix rtl $DESIGN
    synth -flatten -top $DESIGN -noabc
    dfflibmap -liberty $CORE_LIB
    abc -D $abc_delay -liberty $CORE_LIB
    clean
    read_liberty -lib $CORE_LIB
    delete t:\$scopeinfo
    check -mapped -assert
    $check_io
    stat -liberty $CORE_LIB ${IO_LIB:+-liberty $IO_LIB}
    clean -purge
    splitnets
    write_verilog -simple-lhs -noattr -noexpr -nohex -nodec mapped.v
"
status=0
bash ../../scripts/close.sh "$sta" | tee closure.log || status=$?
if (( status != 0 && status != 3 )); then exit "$status"; fi
yosys -q -p "read_liberty -ignore_miss_func $CORE_LIB; write_verilog -noattr cells.v"
if [[ $LAB == lab08 ]]; then
    iverilog -g2012 -Dfunctional -s tb -o pad ../../codebase/lab08/tb/pad.sv ../ics55/gpio.v ../../codebase/lab08/rtl/i2c_chip.v
    vvp pad | tee pad.log
    cd course/sim
    for test in chip gate; do
        if [[ $test == chip ]]; then
            sources=(../src/*.v ../../../../codebase/lab08/rtl/i2c_chip.v)
        else
            sources=(../../cells.v ../../closed.v)
        fi
        iverilog -g2012 -Dfunctional -s i2c_tb -Dreset_test -Drw_test -DGATE -DDIRECTED -I../../../../codebase/lab08 \
            -o "$test" ../tb/chip_tb.v ../../../ics55/gpio.v "${sources[@]}"
        vvp "$test" | tee "../../$test.log"
        grep -Eq 'right result: +111$' "../../$test.log"
        grep -Eq 'error result: +0$' "../../$test.log"
        mv ../wave.vcd "../../$test.vcd"
    done
else
    cd course
    iverilog -g2012 -s SIM -o gate ../cells.v ../closed.v G_TWO_STAGE_CPU.v FAKE_CPU.v MONITOR.v SIM_gate.v
    vvp gate | tee ../gate.log
    grep -q 'Test Pass' ../gate.log
    test "$(grep -c ' OK ' ../gate.log)" = 24
fi
exit "$status"
