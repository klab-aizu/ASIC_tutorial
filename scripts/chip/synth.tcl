# Synthesis of uart_sram_chip. Run it with scripts/chip/run_synth.sh
set ROOT $env(TUT_ROOT); set SC $env(SC); set PAD sky130_ef_io__gpiov2_pad_wrapped
file mkdir rpt out
set_db init_lib_search_path [list $SC/lib $env(IO)/lib]
set_db library [list sky130_fd_sc_hd__ss_100C_1v60.lib ${PAD}_ss_ss_100C_1v60_3v00.lib $env(RAM_LIB)]
set_db lef_library [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef \
  $env(IO)/lef/sky130_ef_io.lef $env(SRAM)/lef/$env(RAM_NAME).lef]
read_hdl [glob $ROOT/design/rtl/*.v $ROOT/design/chip/*.v]
elaborate uart_sram_chip
check_design -unresolved
read_sdc $ROOT/design/constraints/uart_sram_chip.sdc
check_timing_intent
set_db use_scan_seqs_for_non_dft false
# Leave the pads exactly as they are written in the RTL
set_db [get_db insts -if {.base_cell.name == *gpiov2*}] .preserve true
syn_generic
syn_map
syn_opt
report_timing -max_paths 5 > rpt/timing.rpt
report_area                > rpt/area.rpt
report_gates               > rpt/gates.rpt
report_design_rules        > rpt/drv.rpt
write_hdl                  > out/uart_sram_chip.v
write_sdc                  > out/uart_sram_chip.sdc
puts "SYNTHESIS_DONE"
