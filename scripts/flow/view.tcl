# Three corners. Slow cells for setup, hot and cold, because nobody knows before which of them is slower.
# Fast cells for hold. There is only a typical library for the RAM.
create_library_set -name lib_slow -timing [list $env(SC)/lib/sky130_fd_sc_hd__ss_100C_1v60.lib $env(RAM_LIB)]
create_library_set -name lib_cold -timing [list $env(SC)/lib/sky130_fd_sc_hd__ss_n40C_1v60.lib $env(RAM_LIB)]
create_library_set -name lib_fast -timing [list $env(SC)/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib $env(RAM_LIB)]
if {[file exists $S(RC)]} { set cap_table [list -cap_table $S(RC)] } else { set cap_table {} }
create_rc_corner -name rc_slow {*}$cap_table -T 100
create_rc_corner -name rc_cold {*}$cap_table -T -40
create_delay_corner -name dc_slow -library_set lib_slow -rc_corner rc_slow
create_delay_corner -name dc_cold -library_set lib_cold -rc_corner rc_cold
create_delay_corner -name dc_fast -library_set lib_fast -rc_corner rc_cold
create_constraint_mode -name func -sdc_files design.sdc
create_analysis_view -name setup_slow -constraint_mode func -delay_corner dc_slow
create_analysis_view -name setup_cold -constraint_mode func -delay_corner dc_cold
create_analysis_view -name hold_fast  -constraint_mode func -delay_corner dc_fast
set_analysis_view -setup {setup_slow setup_cold} -hold {hold_fast}
