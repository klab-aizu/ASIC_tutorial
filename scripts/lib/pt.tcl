# Load a netlist into PrimeTime and describe its surroundings. Used by scripts/timing.sh and scripts/power.sh.
set power_enable_analysis true
set link_path "* $env(PT_DB)"
read_verilog $env(PT_NETLIST)
current_design $env(PT_TOP)
link_design
create_clock -name clk -period $env(PT_PERIOD) [get_ports clk]
set in [remove_from_collection [all_inputs] [get_ports clk]]
set_input_delay 0 -clock clk $in
set_false_path -hold -from $in                             ;# hold is checked between our own flip-flops only
set_output_delay 0 -clock clk [all_outputs]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 $in
set_load 0.01 [all_outputs]
update_timing
if {[info exists env(PT_VCD)]} {                           ;# only for scripts/power.sh
  report_timing -nosplit > timing.rpt
  read_vcd -strip_path $env(PT_SCOPE) $env(PT_VCD)
  report_switching_activity > activity.rpt
  update_power
  report_power -nosplit > power.rpt
  exit
}
