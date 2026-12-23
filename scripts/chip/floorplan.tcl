set SC $env(SC); set RAM $env(RAM_NAME); set CELL sky130_fd_sc_hd__
file mkdir rpt out db
set init_verilog $env(TUT_ROOT)/work/chip_syn/out/uart_sram_chip.v
set init_top_cell uart_sram_chip
set init_lef_file [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef \
  $env(TUT_ROOT)/work/lib/pads.lef $env(SRAM)/lef/$RAM.lef]
set init_mmmc_file $env(TUT_ROOT)/scripts/chip/view.tcl
# The bond pads of the supply pads get nets of their own, because each one is a pin of the chip
set init_pwr_net {VCCD VDDIO VDDIO_Q VDDA pad_vccd1 pad_vccd2 pad_vddio pad_vdda}
set init_gnd_net {VSSD VSSIO VSSIO_Q VSSA pad_vssd1 pad_vssd2 pad_vssio pad_vssa}
init_design
setDesignMode -process 130 -bottomRoutingLayer met1 -topRoutingLayer met5
setMultiCpuUsage -localCpu 4

# Keep the die at the exact size of the pad ring (by default it is rounded to the cell grid)
setFPlanMode -snapDieGrid manufacturing
floorPlan -site unithd -b 0 0 1064 984 0 0 1064 984 252 252 812 732
source $env(TUT_ROOT)/scripts/chip/padring.tcl
if {[dbGet top.fPlan.box] ne "{0.0 0.0 1064.0 984.0}"} { error "die is [dbGet top.fPlan.box]" }
source $env(TUT_ROOT)/scripts/chip/pad_nets.tcl

placeInstance u_core_u_ram 316 331 R0 -fixed
addHaloToBlock 8 8 8 8 u_core_u_ram
addEndCap -preCap ${CELL}decap_3 -postCap ${CELL}decap_3 -prefix ENDCAP
addWellTap -cell ${CELL}tapvpwrvgnd_1 -cellInterval 26 -checkerBoard -prefix WELLTAP

addRing -nets {VCCD VSSD} -type core_rings -follow core -layer {top met5 bottom met5 left met4 right met4} -width 4 -spacing 2 -offset 3
addStripe -nets {VCCD VSSD} -layer met4 -direction vertical -width 1.6 -spacing 1.6 -set_to_set_distance 40 -start_offset 10
addStripe -nets {VCCD VSSD} -layer met5 -direction horizontal -width 1.6 -spacing 3.4 -set_to_set_distance 40 -start_offset 10

# Straps on met3 from the core side of each 1.8 V power pad to the core ring
foreach {inst net} {p_vccd1 VCCD p_vccd2 VCCD p_vssd1 VSSD p_vssd2 VSSD} {
  lassign [lindex [dbGet [dbGet top.insts.name $inst -p].box] 0] x1 y1 x2 y2
  foreach {a b} {0.5 24.5 50.755 74.7} {
    if {$y1 < 400} { set r [list [expr {$x2-$b}] [expr {$y2-3}] [expr {$x2-$a}] 249] } \
    else           { set r [list [expr {$x1+$a}] 735 [expr {$x1+$b}] [expr {$y1+3}]] }
    add_shape -net $net -layer met3 -rect $r -shape STRIPE -status ROUTED
  }
}
editPowerVia -nets {VCCD VSSD} -bottom_layer met3 -top_layer met5 -orthogonal_only 0 -add_vias 1 -area {252 200 812 252}
editPowerVia -nets {VCCD VSSD} -bottom_layer met3 -top_layer met5 -orthogonal_only 0 -add_vias 1 -area {252 732 812 790}
sroute -nets {VCCD VSSD} -connect {corePin blockPin} -blockPin useLef -allowJogging 1 -allowLayerChange 1 -layerChangeRange {met1 met5}
saveDesign db/1_power.enc
