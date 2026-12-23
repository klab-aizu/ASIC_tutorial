# Constraints for the chip with pads. Times in ns, capacitance in pF.
create_clock -name clk -period 20.0 [get_ports clk]          ;# 50 MHz
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold  0.10 [get_clocks clk]

# The signals now come from the board, so the edges are slower and the load is larger.
set_input_transition 1.0 [get_ports {clk rst_n rxd}]
set_load 10.0 [get_ports txd]
set_input_delay  4.0 -clock clk [get_ports rst_n]
set_output_delay 4.0 -clock clk [get_ports txd]
set_false_path -from [get_ports rxd]
