# The commands of the guide "Basics 4", one after the other. Start with:
#   genus -files genus_press.tcl
set_db init_lib_search_path $env(SC)/lib
set_db library sky130_fd_sc_hd__ss_100C_1v60.lib
read_hdl -language sv press.sv
elaborate press
create_clock -name clk -period 10
set_input_delay 0 -clock clk [all_inputs]
set_output_delay 0 -clock clk [all_outputs]
syn_generic
syn_map
syn_opt
report_gates
report_timing
