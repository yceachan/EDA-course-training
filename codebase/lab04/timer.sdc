# Course timing budgets (ns). The current Yosys mapping flow does not read SDC.
create_clock -name SYSCLK -period 20 [get_ports SYSCLK]
set_input_delay -clock SYSCLK -max 1.5 [get_ports START]
set_input_delay -clock SYSCLK -max 2.5 [get_ports {TIME_MIN[*]}]
set_input_delay -clock SYSCLK -max 3.0 [get_ports {TIME_SEC[*]}]
set_output_delay -clock SYSCLK -max 2.0 [get_ports {MINUTE[*] TIME_UP}]
set_output_delay -clock SYSCLK -max 3.0 [get_ports {SECOND[*]}]
# Nangate45 capacitance unit is fF. Retain the example budget as a local assumption.
set_load 3.0 [get_ports {SECOND[*]}]
set_load 2.0 [get_ports {MINUTE[*]}]
set_load 1.5 [get_ports TIME_UP]
