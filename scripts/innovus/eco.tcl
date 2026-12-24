# Apply a list of cell changes to the finished layout and write new output files. See eco.sh.
set CELL sky130_fd_sc_hd__
restoreDesign $env(TUT_ROOT)/work/pnr/db/4_route.enc.dat uart_sram
file mkdir out rpt db
setEcoMode -updateTiming false -refinePlace false -batchMode false -honorDontUse false
deleteFiller -prefix FILL
source $env(ECO_FILE)
refinePlace -preserveRouting true
addFiller -cell [list ${CELL}fill_8 ${CELL}fill_4 ${CELL}fill_2 ${CELL}fill_1] -prefix FILL
ecoRoute
saveDesign db/eco.enc
verify_drc -limit 1000 -report rpt/drc.rpt
saveNetlist out/uart_sram.v
extractRC
rcOut -rc_corner rc_slow -spef out/uart_sram.spef
puts "ECO_DONE"
