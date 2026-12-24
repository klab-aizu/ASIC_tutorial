# The complete synthesis of the digit reader. Called by scripts/hand_off.sh synth
set TOP reader
set_db max_cpus_per_server 1

# 1. The cells: slow transistors, 1.60 V, 100 C (or -40 C with the word cold)
set_db init_lib_search_path $env(SC)/lib
set_db library sky130_fd_sc_hd__$env(HO_CORNER).lib
set_db [get_db lib_cells *lpflow*] .dont_use true          ;# special cells for low power designs
set_db [get_db lib_cells *dly*] .dont_use true             ;# delay cells
set_db use_scan_seqs_for_non_dft false
set_db lp_insert_clock_gating true

# 2. The design
read_hdl -language sv $env(HO_FILES)
elaborate $TOP
check_design > check_design.rpt
check_design -unresolved

# 3. The constraints
read_sdc $env(HO_SDC)
check_timing_intent -verbose > check_timing.rpt
check_timing_intent

# 4. The work
syn_generic
syn_map
syn_opt

# 5. The reports: read them all
report_timing -max_paths 10 > timing.rpt
report_area                 > area.rpt
report_gates                > gates.rpt
report_clock_gating         > gating.rpt
report_design_rules         > rules.rpt
report_qor                  > qor.rpt

# 6. The files for the next team
write_hdl > $TOP.v
file copy -force $env(HO_SDC) $TOP.sdc
write_sdf -version 3.0 -edges check_edge -setuphold split -recrem split > $TOP.sdf
puts "HAND_OFF_DONE"
