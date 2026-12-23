# Place and route of uart_sram. Run it with scripts/innovus/run.sh
set SC $env(SC); set RAM $env(RAM_NAME); set CELL sky130_fd_sc_hd__
file mkdir rpt out db

# 1. Import
set init_verilog $env(TUT_ROOT)/work/syn/out/uart_sram.v
set init_top_cell uart_sram
set init_lef_file [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef $env(SRAM)/lef/$RAM.lef]
set init_mmmc_file $env(TUT_ROOT)/scripts/innovus/view.tcl
set init_pwr_net VPWR
set init_gnd_net VGND
init_design
setDesignMode -process 130 -bottomRoutingLayer met1 -topRoutingLayer met5
setMultiCpuUsage -localCpu 4
foreach p {VPWR VPB vccd1} { globalNetConnect VPWR -type pgpin -pin $p -inst * }
foreach p {VGND VNB vssd1} { globalNetConnect VGND -type pgpin -pin $p -inst * }
globalNetConnect VPWR -type tiehi
globalNetConnect VGND -type tielo

# 2. Floorplan: RAM in the top right corner, logic below it and to its left
floorPlan -site unithd -s 560 480 16 16 16 16
placeInstance u_ram 80 95 R0 -fixed
addHaloToBlock 8 8 8 8 u_ram
editPin -pin {clk rst_n rxd txd} -side Left -layer met3 -spreadType center -spacing 20 -fixedPin 1 -snap TRACK
addEndCap -preCap ${CELL}decap_3 -postCap ${CELL}decap_3 -prefix ENDCAP
addWellTap -cell ${CELL}tapvpwrvgnd_1 -cellInterval 26 -checkerBoard -prefix WELLTAP

# 3. Power: ring, vertical met4 in the logic area, horizontal met5 over everything
addRing -nets {VPWR VGND} -type core_rings -follow core -layer {top met5 bottom met5 left met4 right met4} -width 3 -spacing 2 -offset 3
addStripe -nets {VPWR VGND} -layer met4 -direction vertical -width 1.6 -spacing 1.6 -set_to_set_distance 40 -start_offset 10
addStripe -nets {VPWR VGND} -layer met5 -direction horizontal -width 1.6 -spacing 3.4 -set_to_set_distance 40 -start_offset 10
sroute -nets {VPWR VGND} -connect {corePin blockPin} -blockPin useLef -allowJogging 1 -allowLayerChange 1 -layerChangeRange {met1 met5}
# Chip-level power pins, placed on the longest met5 wire of each net
foreach net {VPWR VGND} {
  set best 0
  foreach w [dbGet [dbGet top.nets.name $net -p].sWires] {
    if {[dbGet $w.layer.name] ne "met5"} continue
    lassign [lindex [dbGet $w.box] 0] x1 y1 x2 y2
    if {$x2 - $x1 > $best} { set best [expr {$x2 - $x1}]; set box [list $x1 $y1 $x2 $y2] }
  }
  createPGPin $net -net $net -geom met5 {*}$box
}
saveDesign db/1_power.enc

# 4. Placement
place_opt_design
setTieHiLoMode -cell ${CELL}conb_1 -maxFanout 10
addTieHiLo
saveDesign db/2_place.enc

# 5. Clock tree
set_ccopt_property buffer_cells   [list ${CELL}clkbuf_2 ${CELL}clkbuf_4 ${CELL}clkbuf_8]
set_ccopt_property inverter_cells [list ${CELL}clkinv_2 ${CELL}clkinv_4 ${CELL}clkinv_8]
set_ccopt_property target_max_trans 0.5
# Leave the clock start time alone. Otherwise the setup slack of the RAM path comes out too good.
set_ccopt_property update_io_latency false
clock_opt_design
optDesign -postCTS
optDesign -postCTS -hold
report_ccopt_skew_groups > rpt/skew.rpt
saveDesign db/3_cts.enc

# 6. Routing
setNanoRouteMode -routeWithTimingDriven true -routeWithSiDriven true
setNanoRouteMode -routeAntennaCellName ${CELL}diode_2 -routeInsertAntennaDiode true
routeDesign
setAnalysisMode -analysisType onChipVariation -cppr both
optDesign -postRoute -setup -hold
addFiller -cell [list ${CELL}fill_8 ${CELL}fill_4 ${CELL}fill_2 ${CELL}fill_1] -prefix FILL
ecoRoute
saveDesign db/4_route.enc

# 7. Checks and reports
verify_drc -limit 1000 -report rpt/drc.rpt
verifyConnectivity -type all -error 100000 -report rpt/connectivity.rpt
verifyProcessAntenna -report rpt/antenna.rpt
timeDesign -postRoute       -outDir rpt -prefix final_setup
timeDesign -postRoute -hold -outDir rpt -prefix final_hold
summaryReport -noHtml -outfile rpt/summary.rpt
report_power > rpt/power.rpt

# 8. Output files. LVS needs the cells with transistors or wells that are not in the logic netlist.
set PHYS [list ${CELL}decap_3 ${CELL}tapvpwrvgnd_1]
saveNetlist out/uart_sram.v
saveNetlist out/uart_sram_pg.v -includePowerGround -includePhysicalCell $PHYS -excludeLeafCell
write_sdf -view setup_slow -recrem split out/uart_sram.sdf
extractRC
rcOut -rc_corner rc_slow -spef out/uart_sram.spef
defOut -floorplan -netlist -routing out/uart_sram.def
streamOut out/uart_sram.gds -mapFile $env(TUT_ROOT)/scripts/innovus/gds.map -units 1000 -mode ALL \
  -merge [list $SC/gds/sky130_fd_sc_hd.gds $env(SRAM)/gds/$RAM.gds]
puts "PNR_DONE"
