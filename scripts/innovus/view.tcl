# Two corners: slow cells for setup, fast cells for hold. The RAM is typical in both.
create_library_set -name lib_slow -timing [list $env(SC)/lib/sky130_fd_sc_hd__ss_100C_1v60.lib $env(RAM_LIB)]
create_library_set -name lib_fast -timing [list $env(SC)/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib $env(RAM_LIB)]
create_rc_corner -name rc_slow -T 100
create_rc_corner -name rc_fast -T -40
create_delay_corner -name dc_slow -library_set lib_slow -rc_corner rc_slow
create_delay_corner -name dc_fast -library_set lib_fast -rc_corner rc_fast
create_constraint_mode -name func -sdc_files $env(TUT_ROOT)/work/syn/out/uart_sram.sdc
create_analysis_view -name setup_slow -constraint_mode func -delay_corner dc_slow
create_analysis_view -name hold_fast  -constraint_mode func -delay_corner dc_fast
set_analysis_view -setup {setup_slow} -hold {hold_fast}
