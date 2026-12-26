read_liberty ../nangate.lib
read_verilog $::env(NETLIST)
link_design $::env(DESIGN)
read_sdc ../../codebase/$::env(LAB)/timing.sdc
if {[info exists ::env(SLOW_INPUT)]} {
    set_input_transition 0.8 [get_ports {scl sda rst_n}]
}
if {[info exists ::env(PAD_LOAD)]} { set_load 20000 [all_outputs] }
check_setup -verbose
report_checks -digits 5 -path_delay max -group_count 3 -fields {slew cap input_pin net}
report_checks -digits 5 -path_delay min -group_count 3 -fields {slew cap input_pin net}
report_checks -from [all_registers -output_pins] -to [all_registers -data_pins] -path_delay max -group_count 1
report_check_types -max_transition -all_violators
report_checks -digits 5 -path_delay min -group_count 3000 -slack_max 0 -format end -no_line_splits
report_tns -digits 5
exit
