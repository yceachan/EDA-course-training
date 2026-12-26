read_liberty $::env(CORE_LIB)
read_verilog mapped.v
link_design $::env(DESIGN)
read_sdc $::env(SDC)
report_checks -path_delay max -group_path_count 3 -digits 5 -fields {slew capacitance fanout}
report_tns -max -digits 5
exit
