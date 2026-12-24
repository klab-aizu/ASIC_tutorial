# Exercise 2: constraints for the digit reader with five mistakes.
# The design is the same as in reader.sdc: 100 MHz, the neighbours need 3 ns on both sides,
# a small load of 0.05 pF at each output. Times in ns, capacitance in pF.

create_clock -name clk -period 100 [get_ports clk]
set_clock_uncertainty -hold  0.1 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]

set_input_delay  3 -clock clk [get_ports pixel[*]]
set_output_delay 3 -clock clk [get_ports {in_ready out_valid result[*]}]

set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [get_ports {rst_n in_valid pixel[*]}]
set_load 50 [all_outputs]

set_false_path -from [get_ports rst_n]
set_false_path -to   [get_ports in_ready]
