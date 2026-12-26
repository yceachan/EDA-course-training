# 1 GHz (1.0 ns) target matching MAC16 specification on ICsprout55 55 nm (ns and pF).
# Core interface: retain 0.15 ns latest arrival. Allow immediate reset release.
create_clock -name clk -period 1.0 [get_ports clk]
set_clock_uncertainty -setup 0.08 [get_clocks clk]
set_clock_uncertainty -hold 0.04 [get_clocks clk]
set_input_transition 0.04 [get_ports {mode in_ready inA inB rst_n}]
set_input_delay -clock clk -max 0.15 [get_ports {mode in_ready inA inB rst_n}]
set_input_delay -clock clk -min 0.15 [get_ports {mode in_ready inA inB}]
set_input_delay -clock clk -min 0.0 [get_ports rst_n]
set_output_delay -clock clk -max 0.15 [get_ports {sum_out out_ready carry}]
set_output_delay -clock clk -min 0.00 [get_ports {sum_out out_ready carry}]
set_load 0.005 [get_ports {sum_out out_ready carry}]
