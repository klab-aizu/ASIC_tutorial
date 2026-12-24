# The same commands as in genus_press.tcl for a design with a clock. Start with:
#   genus -files genus_blink.tcl
set_db init_lib_search_path $env(SC)/lib
set_db library sky130_fd_sc_hd__ss_100C_1v60.lib
read_hdl -language sv blink.sv
elaborate blink
create_clock -name clk -period 10 [get_ports clk]
set_input_delay 0 -clock clk [get_ports rst_n]
set_output_delay 0 -clock clk [all_outputs]
syn_generic
syn_map
syn_opt
report_gates
report_timing
