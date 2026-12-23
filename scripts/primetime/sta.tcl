source $env(TUT_ROOT)/scripts/primetime/load.tcl
update_timing -full
file mkdir rpt; set c $env(CORNER)
check_timing -verbose                                                > rpt/check_$c.rpt
report_annotated_parasitics                                          > rpt/spef_$c.rpt
report_analysis_coverage                                             > rpt/coverage_$c.rpt
report_constraint -all_violators                                     > rpt/violators_$c.rpt
report_timing -delay_type max -path_type full_clock_expanded -nosplit -max_paths 3 -slack_lesser_than 1000 > rpt/setup_$c.rpt
report_timing -delay_type min -path_type full_clock_expanded -nosplit -max_paths 3 -slack_lesser_than 1000 > rpt/hold_$c.rpt
puts "SLACK $c setup [get_attribute [get_timing_paths -delay_type max] slack] hold [get_attribute [get_timing_paths -delay_type min] slack]"
exit
