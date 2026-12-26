# Course timing budgets (ns).
create_clock -name SYSCLK -period 20 [get_ports SYSCLK]
set_input_delay -clock SYSCLK -max 1.5 [get_ports {START RST_B}]
set_input_delay -clock SYSCLK -max 2.5 [get_ports {TIME_MIN[*]}]
set_input_delay -clock SYSCLK -max 3.0 [get_ports {TIME_SEC[*]}]
set_output_delay -clock SYSCLK -max 2.0 [get_ports {MINUTE[*] TIME_UP}]
set_output_delay -clock SYSCLK -max 3.0 [get_ports {SECOND[*]}]
# ICsprout55 uses pF. Preserve the 3, 2 and 1.5 fF loads.
set_load 0.003 [get_ports {SECOND[*]}]
set_load 0.002 [get_ports {MINUTE[*]}]
set_load 0.0015 [get_ports TIME_UP]
