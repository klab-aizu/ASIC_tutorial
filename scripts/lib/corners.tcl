# Called by scripts/hand_off.sh timing: check the netlist in several corners with PrimeTime
set f [open corners.txt w]
puts $f [format "%-14s %-38s %10s %8s %10s %8s" corner meaning "setup ns" paths "hold ns" paths]
foreach {corner meaning} {
  ss_100C_1v60 "slow transistors, hot, low voltage"
  ss_n40C_1v60 "slow transistors, cold, low voltage"
  tt_025C_1v80 "typical transistors"
  ff_n40C_1v95 "fast transistors, cold, high voltage" } {
  remove_design -all; remove_lib -all
  set link_path "* $env(CELLS)/sky130_fd_sc_hd__$corner.db"
  read_verilog $env(HO_TOP).v; current_design $env(HO_TOP); link_design
  read_sdc $env(HO_TOP).sdc
  update_timing
  set row [format "%-14s %-38s" $corner $meaning]
  foreach {type name width} {max setup 10 min hold 10} {
    set worst [get_attribute [get_timing_paths -delay_type $type] slack]
    set bad [sizeof_collection [get_timing_paths -delay_type $type -slack_lesser_than 0 -max_paths 10000]]
    append row [format " %10.2f %8d" $worst $bad]
    report_timing -delay_type $type -nosplit -max_paths 3 > ${name}_$corner.rpt
  }
  puts $f $row
}
close $f
check_timing -verbose > pt_check.rpt
exit
