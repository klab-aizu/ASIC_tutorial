# The surroundings of the digit reader. Times in ns, capacitance in pF.

# 1. The clock: 100 MHz
create_clock -name clk -period 10 [get_ports clk]
set_clock_uncertainty -setup 0.5 [get_clocks clk]
set_clock_uncertainty -hold  0.1 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]

# 2. The other chips use a part of the cycle, too
set_input_delay  3 -clock clk [get_ports {in_valid pixel[*]}]
set_output_delay 3 -clock clk [get_ports {in_ready out_valid result[*]}]

# 3. What is connected to the pins
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [get_ports {rst_n in_valid pixel[*]}]
set_load 0.05 [all_outputs]

# 4. Exceptions: rst_n may come at any time, reset_sync takes care of it
set_false_path -from [get_ports rst_n]
