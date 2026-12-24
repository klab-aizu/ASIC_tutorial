# Read the routed netlist, the wire parasitics and the constraints for one corner
#   CORNER   ss_100C_1v60, ff_n40C_1v95 or tt_025C_1v80
#   DIR      folder with the netlist and the SPEF file (default: work/pnr/out)
#   SDC      constraints file (default: design/constraints/uart_sram.sdc)
proc env_or {name default} { if {[info exists ::env($name)] && $::env($name) ne ""} { return $::env($name) }; return $default }
set ROOT $env(TUT_ROOT)
set DIR  [env_or DIR $ROOT/work/pnr/out]
set SDC  [env_or SDC $ROOT/design/constraints/uart_sram.sdc]
set_app_var sh_continue_on_error false
set_app_var search_path "$ROOT/work/db"
set_app_var link_path "* sc_$env(CORNER).db ram_TT.db"
read_verilog $DIR/uart_sram.v
current_design uart_sram
link_design
read_parasitics $DIR/uart_sram.spef
read_sdc $SDC
set_propagated_clock [all_clocks]
