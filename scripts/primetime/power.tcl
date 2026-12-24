# Power in the typical corner. SAIF is the activity file of the gate-level simulation.
set_app_var power_enable_analysis true
suppress_message {RC-005 RC-008}
source $env(TUT_ROOT)/scripts/primetime/load.tcl
file mkdir rpt
read_saif [env_or SAIF $ROOT/work/sim_gate/uart_sram.saif] -strip_path tb_uart_sram/dut
report_switching_activity > rpt/activity.rpt
update_power
report_power                                            > rpt/power.rpt
report_power -hierarchy                                 > rpt/power_hier.rpt
report_power -cell_power -nworst 20 -sort_by total_power -nosplit > rpt/power_cells.rpt
puts "POWER [get_attribute [current_design] total_power] W"
if {![info exists env(KEEP)]} { exit }
