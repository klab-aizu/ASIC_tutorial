# Constraints for uart_sram. Times in ns, capacitance in pF.
create_clock -name clk -period 20.0 [get_ports clk]          ;# 50 MHz
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold  0.10 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]

set_input_delay  4.0 -clock clk [get_ports {rst_n rxd}]
set_output_delay 4.0 -clock clk [get_ports txd]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [get_ports {rst_n rxd}]
set_load 0.05 [get_ports txd]

# rxd is asynchronous and goes straight into the two-stage synchronizer.
set_false_path -from [get_ports rxd]
