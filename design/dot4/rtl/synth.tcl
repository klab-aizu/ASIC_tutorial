# How the netlist dot4.v was made with Genus (you don't need to run this):
#   mkdir -p work/syn; cd work/syn; genus -batch -files $TUT_ROOT/design/dot4/rtl/synth.tcl
set D $env(TUT_ROOT)/design/dot4
set_db init_lib_search_path $env(SC)/lib
set_db library [list sky130_fd_sc_hd__ss_n40C_1v60.lib $env(RAM_LIB)]
set_db lef_library [list $env(SC)/techlef/sky130_fd_sc_hd__nom.tlef $env(SC)/lef/sky130_fd_sc_hd.lef $env(SRAM)/lef/$env(RAM_NAME).lef]
set_db [get_db lib_cells *lpflow*] .dont_use true
set_db [get_db lib_cells *dly*] .dont_use true
set_db use_scan_seqs_for_non_dft false
read_hdl $D/rtl/dot4.v
elaborate dot4
check_design -unresolved
read_sdc $D/dot4.sdc
syn_generic
syn_map
syn_opt
report_timing -max_paths 3 > timing.rpt
report_area > area.rpt
report_qor > qor.rpt
write_hdl > dot4.v
puts "SYNTHESIS_DONE"
