# Run from build/<lab> with the RTL top name as the sole argument.
set lab [file tail [pwd]]
if {$lab ni {lab01 lab02}} {error "Only lab01 and the lab02 pixel core use this OOC flow"}
set top [lindex $argv 0]
read_verilog [glob ../../codebase/$lab/rtl/*.v]
if {$lab ne "lab01"} {
    read_xdc ../../constraints/$lab.xdc
}
synth_design -top $top -part xc7z010clg400-1 -mode out_of_context
report_utilization -file utilization.rpt
write_checkpoint -force synth.dcp
if {$lab ne "lab01"} {
    report_clocks -file clocks.rpt
    report_timing_summary -file timing.rpt
}
