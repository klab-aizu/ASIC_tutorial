# One corner of the last timing check. Called by signoff.sh
foreach v {DB LIB RUN TOP SPEF TYPE C DERATE} { set $v $env($v) }
set link_path "* $DB/$LIB.db"
if {[file exists $DB/ram.db]} { append link_path " $DB/ram.db" }
read_verilog $RUN/out/$TOP.v
link_design $TOP
if {[catch {source -echo $RUN/design.sdc} e]} { puts "STOP the constraints have an error: $e"; exit }
set_propagated_clock [all_clocks]              ;# the clock tree is real now
if {![read_parasitics -format spef $RUN/out/$SPEF.spef]} { puts "STOP the SPEF file does not fit"; exit }
report_annotated_parasitics > $C.wires
set_operating_conditions -analysis_type on_chip_variation
set timing_remove_clock_reconvergence_pessimism true
if {$DERATE > 0} {
  set_timing_derate -early [expr {1 - $DERATE / 100.0}]
  set_timing_derate -late  [expr {1 + $DERATE / 100.0}]
}
update_timing -full
set bad [get_timing_paths -delay_type $TYPE -max_paths 5000 -slack_lesser_than 0]
set sum 0
foreach_in_collection p $bad { set sum [expr {$sum + [get_attribute $p slack]}] }
set worst [get_attribute [get_timing_paths -delay_type $TYPE] slack]
redirect $C.path { report_timing -delay_type $TYPE -path_type full_clock_expanded -input_pins -nosplit -significant_digits 3 }
redirect $C.check { check_timing -verbose }
redirect $C.limits { report_constraint -all_violators -max_transition -max_capacitance -nosplit }
set open 0
foreach_in_collection n [get_nets -hierarchical *] {
  if {[sizeof_collection [get_pins -quiet -leaf -of $n]] > 1 && [get_attribute -quiet $n has_detailed_parasitics] ne "true"} { incr open }
}
puts [format "RESULT %-6s %-14s %-6s %10.3f %10.3f %8d %18d" $C $LIB $SPEF $worst $sum [sizeof_collection $bad] $open]
exit
