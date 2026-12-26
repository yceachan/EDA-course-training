# ns and fF. Core load only. The 20 pF IO stress run is separate.
create_clock -name clk -period 20 [get_ports clk]
set_clock_uncertainty -setup 0.5 [get_clocks clk]
set_clock_uncertainty -hold 0.2 [get_clocks clk]
# Post-receiver slew assumption for the digital core.
set_input_transition 0.1 [get_ports {scl sda rst_n}]
set_input_delay -clock clk -max 12 [get_ports {scl sda rst_n}]
set_input_delay -clock clk -min 0 [get_ports {scl sda rst_n}]
set_output_delay -clock clk -max 12 [all_outputs]
set_output_delay -clock clk -min 0 [all_outputs]
set_load 10 [all_outputs]
