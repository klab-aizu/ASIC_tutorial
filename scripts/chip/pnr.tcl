# Place and route of uart_sram_chip. Run it with scripts/chip/run_pnr.sh
source $env(TUT_ROOT)/scripts/chip/floorplan.tcl

# These nets run at 3.3 V between pins of the same pad. No 1.8 V cell may be added to them.
set hv [concat [dbGet top.nets.name p_*_hi -p] [dbGet top.nets.name p_*_lo -p]]
foreach n $hv { dbSet $n.dontTouch true }
puts "LOCKED [llength $hv] nets: [lsort -unique [dbGet $hv.dontTouch]]"

place_opt_design
setTieHiLoMode -cell ${CELL}conb_1 -maxFanout 10
addTieHiLo
saveDesign db/2_place.enc

set_ccopt_property buffer_cells   [list ${CELL}clkbuf_2 ${CELL}clkbuf_4 ${CELL}clkbuf_8]
set_ccopt_property inverter_cells [list ${CELL}clkinv_2 ${CELL}clkinv_4 ${CELL}clkinv_8]
set_ccopt_property target_max_trans 0.5
set_ccopt_property update_io_latency false
clock_opt_design
optDesign -postCTS
optDesign -postCTS -hold
report_ccopt_skew_groups > rpt/skew.rpt
saveDesign db/3_cts.enc

setNanoRouteMode -routeWithTimingDriven true -routeWithSiDriven true
setNanoRouteMode -routeAntennaCellName ${CELL}diode_2 -routeInsertAntennaDiode true
routeDesign
setAnalysisMode -analysisType onChipVariation -cppr both
optDesign -postRoute -setup -hold
addFiller -cell [list ${CELL}fill_8 ${CELL}fill_4 ${CELL}fill_2 ${CELL}fill_1] -prefix FILL
ecoRoute
saveDesign db/4_route.enc

verify_drc -limit 1000 -report rpt/drc.rpt
verifyConnectivity -type regular -error 100000 -report rpt/connectivity.rpt
verifyProcessAntenna -report rpt/antenna.rpt
timeDesign -postRoute       -outDir rpt -prefix final_setup
timeDesign -postRoute -hold -outDir rpt -prefix final_hold

set PHYS [concat ${CELL}decap_3 ${CELL}tapvpwrvgnd_1 [dbGet head.libCells.name sky130_ef_io__*]]
saveNetlist out/uart_sram_chip.v
saveNetlist out/uart_sram_chip_pg.v -includePowerGround -includePhysicalCell $PHYS -excludeLeafCell
write_sdf -view setup_slow -recrem split out/uart_sram_chip.sdf
extractRC
rcOut -rc_corner rc_slow -spef out/uart_sram_chip.spef
streamOut out/uart_sram_chip.gds -mapFile $env(TUT_ROOT)/scripts/innovus/gds.map -units 1000 -mode ALL \
  -merge [list $SC/gds/sky130_fd_sc_hd.gds $env(SRAM)/gds/$RAM.gds $env(IO)/gds/sky130_ef_io.gds \
  $env(IO)/gds/sky130_fd_io.gds $env(IO)/gds/sky130_ef_io__gpiov2_pad_wrapped.gds \
  $env(IO)/gds/sky130_ef_io__connect_vcchib_vccd_and_vswitch_vddio_slice_20um.gds]
puts "PNR_DONE"
