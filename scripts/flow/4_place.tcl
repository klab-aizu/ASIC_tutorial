# Step 4: a place for every cell, and the first repair of the timing
setOptMode -effort $S(EFFORT)
if {$S(MAX_DENSITY) ne "none"} { setPlaceMode -place_global_max_density $S(MAX_DENSITY) }
if {$S(CONGESTION) ne "auto"} { setPlaceMode -place_global_cong_effort $S(CONGESTION) }
set_interactive_constraint_modes func
foreach c {probe_p lpflow_ dlymetal} { catch { set_dont_use [get_lib_cells */${CELL}${c}*] } }
place_opt_design
setTieHiLoMode -cell ${CELL}conb_1 -maxFanout 10
addTieHiLo
timeDesign -preCTS -outDir rpt -prefix 4_place
reportCongestion -overflow > rpt/congestion.rpt
