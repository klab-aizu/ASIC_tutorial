# Step 5: the clock tree, then setup and hold with the real clock
if {$S(CLOCK_TREE)} {
  set_ccopt_property buffer_cells   [list ${CELL}clkbuf_2 ${CELL}clkbuf_4 ${CELL}clkbuf_8]
  set_ccopt_property inverter_cells [list ${CELL}clkinv_2 ${CELL}clkinv_4 ${CELL}clkinv_8]
  set_ccopt_property target_max_trans 0.5
  if {$S(TARGET_SKEW) ne "auto"} { set_ccopt_property target_skew $S(TARGET_SKEW) }
  # Leave the clock start time alone. Otherwise the paths to the pins look better than they are.
  set_ccopt_property update_io_latency false
  if {$S(USEFUL_SKEW)} { clock_opt_design } else { clock_opt_design -cts }
  report_ccopt_skew_groups > rpt/skew.rpt
  report_ccopt_clock_trees > rpt/clock_tree.rpt
}
timeDesign -postCTS -outDir rpt -prefix 5_clock_before
timeDesign -postCTS -hold -outDir rpt -prefix 5_clock_before
optDesign -postCTS
if {$S(HOLD_FIX)} { optDesign -postCTS -hold }
timeDesign -postCTS -outDir rpt -prefix 5_clock
timeDesign -postCTS -hold -outDir rpt -prefix 5_clock
