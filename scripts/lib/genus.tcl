# Called by scripts/synth.sh. SYN_RUNS holds "number|top|ns|parameter|files;" for every run.
set_db max_cpus_per_server 1                               ;# small designs, and other people use this computer
set_db init_lib_search_path $env(SC)/lib
set_db library sky130_fd_sc_hd__ss_100C_1v60.lib          ;# slow transistors, 100 C, 1.60 V
set_db [get_db lib_cells *lpflow*] .dont_use true          ;# special cells for low power designs
set_db [get_db lib_cells *dly*] .dont_use true             ;# delay cells
set_db use_scan_seqs_for_non_dft false
if {[info exists env(SYN_GATING)] && $env(SYN_GATING)} { set_db lp_insert_clock_gating true }
foreach run [split [string trimright $env(SYN_RUNS) ";"] ";"] {
  lassign [split $run "|"] num top period par files
  set name ${top}_[string map {= ""} $par]_$period; regsub {_-_} $name _ name; file mkdir $name
  read_hdl -language sv $files
  if {$par eq "-"} { elaborate $top } else { elaborate $top -parameters [list [split $par =]] }
  set d [get_db designs]
  # The clock. A design without a clock pin gets one that exists only on paper.
  set clocks {}; foreach p {clk clk_a clk_b wclk rclk} { if {[llength [get_ports -quiet $p]]} { lappend clocks $p } }
  foreach p $clocks { create_clock -name $p -period $period [get_ports $p] }
  if {![llength $clocks]} { create_clock -name clk -period $period }
  set in [all_inputs]; foreach p $clocks { set in [remove_from_collection $in [get_ports $p]] }
  if {[llength $clocks] < 2} { set_input_delay 0 -clock clk $in; set_output_delay 0 -clock clk [all_outputs]
  } else {                                                   ;# two clocks: only paths within one clock have a limit
    eval set_clock_groups -asynchronous [join [lmap p $clocks { list -group $p }]]
  }
  set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 $in; set_load 0.01 [all_outputs]
  syn_generic
  if {$env(SYN_GUI)} { write_hdl -generic > $name/generic.v }
  syn_map; syn_opt
  report_timing > $name/timing.rpt; report_gates > $name/gates.rpt; report_area > $name/area.rpt; write_hdl > $name/netlist.v; write_sdc > $name/design.sdc
  set area 0; set n 0; set ff 0
  foreach i [get_db insts] { set area [expr {$area + [get_db $i .area]}]; incr n; if {[get_db $i .is_sequential]} { incr ff } }
  set slack [get_db $d .slack]; set delay "-"                ;# a dash if there is no path to measure
  if {[string is double -strict $slack] && abs($slack) < 1e9} { set delay [format %.2f [expr {$period - $slack / 1000.0}]] }
  set table [open row_$num.txt w]
  puts $table [format "%-18s %-8s %8s %10.0f %10s %7d %6d" $top $par $period $area $delay $n $ff]; close $table
  if {!$env(SYN_GUI)} { delete_obj $d }
}
if {$env(SYN_GUI)} { gui_show; after 2000; update; gui_sv_load [get_db designs] } else { exit }
