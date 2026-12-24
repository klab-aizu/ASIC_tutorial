# Step 1: read the netlist, the shapes of the cells, the timing libraries and the constraints
set init_verilog $env(NETLIST)
set init_top_cell $DESIGN
set init_lef_file [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef]
if {$DESIGN eq "dot4"} { lappend init_lef_file $env(SRAM)/lef/$RAM.lef }
set init_mmmc_file $env(FLOW)/view.tcl
set init_pwr_net VPWR
set init_gnd_net VGND
init_design
setDesignMode -process 130 -bottomRoutingLayer met1 -topRoutingLayer $S(TOP_LAYER)
setMultiCpuUsage -localCpu 4

# Which supply net goes to which supply pin. The substrate pin VNB follows in step 7:
# it has no wire, only the tap cells, so the check of the wires would complain about it.
set ram [expr {$DESIGN eq "dot4"}]       ;# the RAM calls its supplies vccd1 and vssd1
foreach p [expr {$ram ? {VPWR VPB vccd1} : {VPWR VPB}}] { globalNetConnect VPWR -type pgpin -pin $p -inst * }
foreach p [expr {$ram ? {VGND vssd1} : {VGND}}] { globalNetConnect VGND -type pgpin -pin $p -inst * }
globalNetConnect VPWR -type tiehi
globalNetConnect VGND -type tielo

checkDesign -netlist -noHtml -outfile rpt/check_netlist.rpt
check_timing -verbose > rpt/check_timing.rpt
timeDesign -prePlace -outDir rpt -prefix 1_import
