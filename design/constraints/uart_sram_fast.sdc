# The same constraints for a clock of 6.4 ns (156 MHz). Used in the timing chapter.
create_clock -name clk -period 6.4 [get_ports clk]
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold  0.10 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]

# The outside world still gets 20% of the period on each side
set_input_delay  1.28 -clock clk [get_ports {rst_n rxd}]
set_output_delay 1.28 -clock clk [get_ports txd]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [get_ports {rst_n rxd}]
set_load 0.05 [get_ports txd]
set_false_path -from [get_ports rxd]
