set_app_var power_enable_analysis true
source $env(TUT_ROOT)/scripts/primetime/load.tcl
file mkdir rpt
read_saif $env(TUT_ROOT)/work/sim_gate/uart_sram.saif -strip_path tb_uart_sram/dut
report_switching_activity > rpt/activity.rpt
update_power
report_power                       > rpt/power.rpt
report_power -hierarchy            > rpt/power_hier.rpt
puts "POWER [get_attribute [current_design] total_power] W"
exit
