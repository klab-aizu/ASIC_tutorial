# Load the practice file with mistakes. Run it with scripts/genus/mistakes.sh
set_db init_lib_search_path $env(SC)/lib
set_db library sky130_fd_sc_hd__ss_100C_1v60.lib
read_hdl [expr {[info exists env(RTL)] ? $env(RTL) : "$env(TUT_ROOT)/design/labs/mistakes.v"}]
elaborate mistakes
if {[info exists env(SDC)]} { read_sdc $env(SDC) }
check_design -all > check_design.rpt
check_timing_intent > check_timing.rpt
puts "LATCHES [get_db [get_db insts -if {.is_latch}] .name]"
