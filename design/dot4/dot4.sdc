# The surroundings of dot4. Times in ns, capacitance in pF.

# 1. The clock: 100 MHz
create_clock -name clk -period 10 [get_ports clk]
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold  0.10 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]

# 2. The neighbours need a part of the cycle, too
set_input_delay  3 -clock clk [remove_from_collection [all_inputs] [get_ports clk]]
set_output_delay 3 -clock clk [all_outputs]

# 3. What is connected to the pins
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [remove_from_collection [all_inputs] [get_ports clk]]
set_load 0.05 [all_outputs]
