# Step 6: the wires, and the last repairs
setNanoRouteMode -routeWithTimingDriven true -routeWithSiDriven $S(SI)
if {$S(ANTENNA)} { setNanoRouteMode -routeAntennaCellName ${CELL}diode_2 -routeInsertAntennaDiode true
} else { setNanoRouteMode -drouteFixAntenna false -routeInsertAntennaDiode false }
routeDesign
setAnalysisMode -analysisType onChipVariation -cppr both
setDelayCalMode -SIAware [expr {[file exists $S(RC)] ? "true" : "false"}]
timeDesign -postRoute -outDir rpt -prefix 6_route_before
timeDesign -postRoute -hold -outDir rpt -prefix 6_route_before
if {$S(HOLD_FIX)} { optDesign -postRoute -setup -hold } else { optDesign -postRoute }
