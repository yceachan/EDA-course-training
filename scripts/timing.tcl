read_liberty $::env(CORE_LIB)
if {$::env(IO_LIB) ne ""} { read_liberty $::env(IO_LIB) }
read_verilog $::env(NETLIST)
link_design $::env(DESIGN)
read_sdc ../../codebase/$::env(LAB)/timing.sdc
check_setup -verbose
report_checks -digits 5 -path_delay max -group_path_count 3 -fields {slew capacitance input_pins net fanout}
report_checks -digits 5 -path_delay min -group_path_count 3 -fields {slew capacitance input_pins net fanout}
report_checks -from [all_registers -output_pins] -to [all_registers -data_pins] -path_delay max -group_path_count 1
if {$::env(LAB) eq "lab08"} {
    report_checks -from [all_registers -output_pins] -fall_to [get_ports SDA] -path_delay max -fields {slew capacitance net input_pins fanout} -digits 5
    report_checks -from [get_ports SDA] -to [all_registers -data_pins] -path_delay max -fields {slew capacitance net input_pins fanout} -digits 5
}
report_check_types -digits 5 -max_slew -max_capacitance -max_fanout -violators
report_checks -digits 5 -path_delay min -group_path_count 3000 -slack_max 0 -format end -no_line_splits
report_checks -digits 5 -path_delay max -group_path_count 3000 -slack_max 0 -format end -no_line_splits
report_tns -max -digits 5
report_tns -min -digits 5
exit
