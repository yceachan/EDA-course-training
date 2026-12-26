# ICsprout55 9T SVT + 3.3V GPIO (55 nm, ns and pF). SDA is the only externally driven output.
create_clock -name clk -period 20 [get_ports clk]
set_clock_uncertainty -setup 0.5 [get_clocks clk]
set_clock_uncertainty -hold 0.2 [get_clocks clk]
set_input_transition 0.4 [get_ports clk]
set_input_transition 0.8 [get_ports {scl SDA rst_n}]
set_input_delay -clock clk -max 12 [get_ports {scl SDA rst_n}]
set_input_delay -clock clk -min 0 [get_ports {scl SDA rst_n}]
set_output_delay -clock clk -max 12 [get_ports SDA]
set_output_delay -clock clk -min 0 [get_ports SDA]
set_load 20 [get_ports SDA]
# i2c/syn/syn.tcl, applied to the course project's mapped top including SDA.
set_max_fanout 32 [current_design]
set_max_transition 1 [current_design]
