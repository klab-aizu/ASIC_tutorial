# Timing of the routed chip for one corner
set ROOT $env(TUT_ROOT); set PNR $ROOT/work/chip_pnr/out; set c $env(CORNER)
set_app_var sh_continue_on_error false
set_app_var search_path "$ROOT/work/db"
set_app_var link_path "* sc_$c.db pad_$c.db ram_TT.db"
read_verilog $PNR/uart_sram_chip.v
current_design uart_sram_chip
link_design
read_parasitics $PNR/uart_sram_chip.spef
read_sdc $ROOT/design/constraints/uart_sram_chip.sdc
set_propagated_clock [all_clocks]
update_timing -full
file mkdir rpt
check_timing -verbose                > rpt/check_$c.rpt
report_analysis_coverage             > rpt/coverage_$c.rpt
report_constraint -all_violators     > rpt/violators_$c.rpt
report_timing -delay_type max -path_type full_clock_expanded -nosplit -max_paths 3 -slack_lesser_than 1000 > rpt/setup_$c.rpt
report_timing -delay_type min -path_type full_clock_expanded -nosplit -max_paths 3 -slack_lesser_than 1000 > rpt/hold_$c.rpt
puts "SLACK $c setup [get_attribute [get_timing_paths -delay_type max] slack] hold [get_attribute [get_timing_paths -delay_type min] slack]"
exit
