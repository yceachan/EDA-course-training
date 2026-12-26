read_liberty $::env(CORE_LIB)
read_verilog $::env(NETLIST)
link_design mac16
read_sdc $::env(SDC)
read_vcd -scope tb/dut -begin_time $::env(BEGIN_PS) -end_time $::env(END_PS) gate.vcd
report_activity_annotation
report_power -digits 6
exit
