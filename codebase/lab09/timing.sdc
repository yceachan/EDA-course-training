# 10 ns from SIM.v. Assumed interface budget: 20% each side; 10 fF load.
create_clock -name CLK -period 10 [get_ports CLK]
set_input_transition 0.1 [get_ports {ADDR* RA1* RA2* OP_CODE* RST_B}]
set_input_delay -clock CLK -max 2 [get_ports {ADDR* RA1* RA2* OP_CODE* RST_B}]
set_input_delay -clock CLK -min 0 [get_ports {ADDR* RA1* RA2* OP_CODE* RST_B}]
set_output_delay -clock CLK -max 2 [all_outputs]
set_output_delay -clock CLK -min 0 [all_outputs]
set_load 10 [all_outputs]
