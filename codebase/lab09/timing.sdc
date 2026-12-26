# 10 ns from SIM.v on ICsprout55 9T SVT (55 nm, ns and pF).
# Assumed synchronous core interface: 20% max budget each side, 0 ns earliest input arrival,
# explicit clock uncertainty, and 0.01 pF (10 fF) output load.
create_clock -name CLK -period 10 [get_ports CLK]
set_clock_uncertainty -setup 0.25 [get_clocks CLK]
set_clock_uncertainty -hold 0.10 [get_clocks CLK]
set_input_transition 0.1 [get_ports {ADDR* RA1* RA2* OP_CODE* RST_B}]
set_input_delay -clock CLK -max 2.0 [get_ports {ADDR* RA1* RA2* OP_CODE* RST_B}]
set_input_delay -clock CLK -min 0.0 [get_ports {ADDR* RA1* RA2* OP_CODE* RST_B}]
set_output_delay -clock CLK -max 2.0 [all_outputs]
set_output_delay -clock CLK -min 0.0 [all_outputs]
set_load 0.01 [all_outputs]
