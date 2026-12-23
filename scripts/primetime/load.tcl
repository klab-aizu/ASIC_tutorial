# Read the routed netlist, the wire parasitics and the constraints for one corner
set ROOT $env(TUT_ROOT); set PNR $ROOT/work/pnr/out
set_app_var sh_continue_on_error false
set_app_var search_path "$ROOT/work/db"
set_app_var link_path "* sc_$env(CORNER).db ram_TT.db"
read_verilog $PNR/uart_sram.v
current_design uart_sram
link_design
read_parasitics $PNR/uart_sram.spef
read_sdc $ROOT/design/constraints/uart_sram.sdc
set_propagated_clock [all_clocks]
