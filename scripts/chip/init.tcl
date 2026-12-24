# Read the chip netlist and set the die and core size. The pad ring comes next, in padring.tcl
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
