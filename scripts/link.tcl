open_vcd link.vcd
log_vcd [get_objects /video_tb/*]
log_vcd [get_objects /video_tb/dut/*]
run all
close_vcd
quit
