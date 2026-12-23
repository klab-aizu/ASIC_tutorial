# Synthesis of uart_sram. Run it with scripts/genus/run.sh
set ROOT $env(TUT_ROOT); set SC $env(SC); set SRAM $env(SRAM); set RAM $env(RAM_NAME)
file mkdir rpt out

# 1. Libraries: slow corner for the cells. The RAM only has a typical corner.
set_db init_lib_search_path $SC/lib
set_db library [list sky130_fd_sc_hd__ss_100C_1v60.lib $env(RAM_LIB)]
set_db lef_library [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef $SRAM/lef/$RAM.lef]

# 2. Read the design
set_db init_hdl_search_path $ROOT/design/rtl
read_hdl {uart_tx.v uart_rx.v mem_ctrl.v uart_sram.v}
elaborate uart_sram
check_design -unresolved
read_sdc $ROOT/design/constraints/uart_sram.sdc
check_timing_intent

# 3. Synthesize. There is no scan chain, so keep scan flip-flops out of the netlist.
set_db use_scan_seqs_for_non_dft false
syn_generic
syn_map
syn_opt

# 4. Reports and output files
report_timing -max_paths 5  > rpt/timing.rpt
report_timing -from [get_cells u_ram] > rpt/timing_ram.rpt
report_area                 > rpt/area.rpt
report_gates                > rpt/gates.rpt
report_qor                  > rpt/qor.rpt
report_power                > rpt/power.rpt
report_design_rules         > rpt/drv.rpt
write_hdl                   > out/uart_sram.v
write_sdc                   > out/uart_sram.sdc
write_sdf -timescale ns -precision 3 > out/uart_sram.sdf
puts "SYNTHESIS_DONE"
