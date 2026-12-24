# Step 7: fill the rows, check everything, write the files for the next tools
addFiller -cell [list ${CELL}fill_8 ${CELL}fill_4 ${CELL}fill_2 ${CELL}fill_1] -prefix FILL
ecoRoute
if {$S(FILL)} {
  #        layer width space, in um
  foreach {l w s} {met1 1.0 0.3  met2 1.0 0.3  met3 2.0 0.4  met4 2.0 0.4  met5 3.0 1.6} {
    setMetalFill -layer $l -windowSize 100 100 -windowStep 50 50 -minDensity 40 -preferredDensity 45 -maxDensity 60 \
      -minWidth $w -maxWidth 5 -minLength $w -maxLength 10 -gapSpacing $s -activeSpacing [expr {2 * $s}]
  }
  addMetalFill -layer {met1 met2 met3 met4 met5} -timingAware sta -slackThreshold 0.2
}
verify_drc -limit 1000 -report rpt/drc.rpt
verifyConnectivity -type all -error 100000 -report rpt/connectivity.rpt
verifyProcessAntenna -report rpt/antenna.rpt
timeDesign -postRoute       -outDir rpt -prefix 7_finish
timeDesign -postRoute -hold -outDir rpt -prefix 7_finish
summaryReport -noHtml -outfile rpt/summary.rpt
report_power > rpt/power.rpt

# LVS needs the cells with transistors or wells that are not in the logic netlist
globalNetConnect VGND -type pgpin -pin VNB -inst *
set PHYS [list ${CELL}decap_3 ${CELL}tapvpwrvgnd_1]
saveNetlist out/$DESIGN.v
saveNetlist out/${DESIGN}_pg.v -includePowerGround -includePhysicalCell $PHYS -excludeLeafCell
extractRC
rcOut -rc_corner rc_slow -spef out/slow.spef
rcOut -rc_corner rc_cold -spef out/cold.spef
defOut -floorplan -netlist -routing out/$DESIGN.def
set gds [list $SC/gds/sky130_fd_sc_hd.gds]
if {$DESIGN eq "dot4"} { lappend gds $env(SRAM)/gds/$RAM.gds }
streamOut out/$DESIGN.gds -mapFile $env(FLOW)/gds.map -units 1000 -mode ALL -merge $gds
