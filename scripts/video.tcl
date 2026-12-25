# From build/lab02 or build/lab03
set lab [file tail [pwd]]
set bars [expr {$lab eq "lab02"}]
set part [expr {$bars ? "xc7z010clg400-1" : "xc7z020clg484-2"}]
set_param general.maxThreads 2
create_project -force video board -part $part
set_property ip_repo_paths [file normalize ../video-ip/vivado-library-master] [current_project]
update_ip_catalog
if {$bars} {
    add_files [glob ../../codebase/lab02/rtl/*.v ../../codebase/lab02/vivado/*.v]
    add_files -fileset constrs_1 [glob ../../constraints/navigator-7010/system.xdc ../../constraints/navigator-7010/hdmi-tx.xdc]
} else {
    add_files [glob vendor/*.v]
    add_files -fileset constrs_1 vendor/mz702p_hdmi.xdc
}
update_compile_order -fileset sources_1
create_bd_design video_bd
proc wireup {first args} {
    foreach dst $args {connect_bd_net [get_bd_pins $first] [get_bd_pins $dst]}
}
proc external {name pin} {
    make_bd_pins_external [get_bd_pins $pin]
    set obj [get_bd_ports -of_objects [get_bd_nets -of_objects [get_bd_pins $pin]]]
    if {[get_property NAME $obj] ne $name} {set_property name $name $obj}
    return [get_bd_ports $name]
}
set tx [create_bd_cell -type ip -vlnv digilentinc.com:ip:rgb2dvi:1.4 tx]
set_property -dict [list CONFIG.kRstActiveHigh false CONFIG.kGenerateSerialClk [expr {!$bars ? "true" : "false"}]] $tx
set pll [create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:* pll]
set_property CONFIG.USE_RESET false $pll
if {$bars} {
    set_property -dict {CONFIG.PRIM_IN_FREQ 50 CONFIG.CLKOUT1_REQUESTED_OUT_FREQ 74.25 CONFIG.CLKOUT2_USED true CONFIG.CLKOUT2_REQUESTED_OUT_FREQ 371.25} $pll
    create_bd_cell -type module -reference pixel_if gen
    set_property CONFIG.FREQ_HZ 50000000 [external sys_clk pll/clk_in1]
    external sys_rst_n gen/sys_rst_n
    wireup pll/locked gen/locked
    wireup pll/clk_out1 gen/pix_clk tx/PixelClk
    wireup pll/clk_out2 tx/SerialClk
    foreach {src dst} {rbg vid_pData hs vid_pHSync vs vid_pVSync de vid_pVDE rst_n aRst_n} {
        wireup gen/$src tx/$dst
    }
    foreach {name pin} {clk_p Clk_p clk_n Clk_n data_p Data_p data_n Data_n} {
        external tmds_$name tx/TMDS_$pin
    }
} else {
    set_property -dict {CONFIG.PRIM_IN_FREQ 100 CONFIG.CLKOUT1_REQUESTED_OUT_FREQ 50} $pll
    create_bd_cell -type module -reference uidelay delay
    create_bd_cell -type module -reference uicfg7611 cfg
    set_property CONFIG.FREQ_HZ 100000000 [external clk_in1_0 pll/clk_in1]
    wireup pll/clk_out1 cfg/clk_i delay/clk_i
    wireup pll/locked delay/rstn_i
    wireup delay/rst_o cfg/rst_n
    wireup cfg/cfg_done tx/aRst_n
    external adv_scl_0 cfg/adv_scl
    external adv_sda_0 cfg/adv_sda
    set_property CONFIG.FREQ_HZ 148500000 [external hdmi_in_clk tx/PixelClk]
    foreach {name pin} {data vid_pData de vid_pVDE hs vid_pHSync vs vid_pVSync} {
        external hdmi_in_$name tx/$pin
    }
    make_bd_intf_pins_external [get_bd_intf_pins tx/TMDS]
}
validate_bd_design
save_bd_design
set bd [get_files video_bd.bd]
set_property synth_checkpoint_mode None $bd
generate_target all $bd
add_files [make_wrapper -files $bd -top]
set_property top video_bd_wrapper [current_fileset]
update_compile_order -fileset sources_1
synth_design -top video_bd_wrapper -part $part
report_utilization -hierarchical -file hierarchy.rpt
report_utilization -file board.rpt
report_clocks -file board-clocks.rpt
report_io -file board-io.rpt
write_checkpoint -force board.dcp
