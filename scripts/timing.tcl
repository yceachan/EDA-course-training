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
if {$::env(LAB) eq "lab10" && $::env(NETLIST) eq "closed.v"} {
    set gates [get_cells -filter "ref_name =~ CKGTX4_*" *]
    set count [llength $gates]
    if {!$count} { error "No MAC16 clock gates found" }
    set enables [get_pins -of_objects $gates -filter "name == E"]
    foreach delay {min max} {
        set paths [find_timing_paths -to $enables -path_delay $delay -group_path_count $count -endpoint_path_count 1]
        if {[llength $paths] != $count} { error "Missing MAC16 clock gating $delay checks" }
        report_checks -to $enables -path_delay $delay -group_path_count $count -format end -no_line_splits -digits 5
    }
}
report_check_types -digits 5 -max_slew -max_capacitance -max_fanout -violators
if {$::env(LAB) eq "lab08"} {
    # Check Liberty and the external limits above before applying the course
    # limit. OpenSTA takes the tighter limit, so a port cannot relax a design.
    set pads {clk rst_n scl SDA}
    foreach name $pads {
        report_check_types -max_slew -digits 5 -net [get_nets $name]
    }
    set_max_transition 1 [current_design]
    if {$::env(NETLIST) eq "closed.v"} {
        report_check_types -max_slew -digits 5 -violators > slew-global-1ns-$::env(CORNER).rpt
    }
    set count 0
    foreach net [get_nets *] {
        if {[get_name $net] in $pads} { continue }
        report_check_types -max_slew -digits 5 -violators -net $net
        incr count
    }
    if {!$count} { error "No internal nets checked" }
    puts "Core max transition 1 ns or tighter Liberty limit on $count internal nets"
}
report_checks -digits 5 -path_delay min -group_path_count 3000 -slack_max 0 -format end -no_line_splits
report_checks -digits 5 -path_delay max -group_path_count 3000 -slack_max 0 -format end -no_line_splits
report_tns -max -digits 5
report_tns -min -digits 5
exit
