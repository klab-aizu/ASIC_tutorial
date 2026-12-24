# Builds a project with the ARM, a DMA and one of our modules, as in session 15, without a click.
#   dma_system name top files MHz bits_in bits_out {parameters of the top module}
# Use it in Vivado in the Tcl Console, for example:
#   source D:/fpga_kv260/labs/15_dma/system.tcl
#   dma_system bright2 bright_top {14_axi_stream/bright.sv 15_dma/axil_regs.sv 15_dma/bright_axi.sv 15_dma/bright_top.v} 100 32 32
set LABS [file normalize [file join [file dirname [info script]] ..]]

proc new_project {name files} {
  global LABS WORK
  if {![info exists WORK]} { set WORK [file normalize $LABS/../work] }
  create_project $name $WORK/$name -part xck26-sfvc784-2LV-c
  set_property board_part xilinx.com:kv260_som:part0:1.3 [current_project]
  foreach f $files { add_files [file normalize [file join $LABS $f]] }
  update_compile_order -fileset sources_1
  create_bd_design system
  create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps
  apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {apply_board_preset "1"} [get_bd_cells ps]
  set_property -dict {CONFIG.PSU__USE__M_AXI_GP0 1 CONFIG.PSU__USE__M_AXI_GP1 0 CONFIG.PSU__USE__M_AXI_GP2 0} [get_bd_cells ps]
}
proc connect_axi {master slave} {
  apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config [list Clk_master Auto Clk_slave Auto Clk_xbar Auto Master $master Slave $slave ddr_seg Auto intc_ip Auto master_apm 0] [get_bd_intf_pins $slave]
}
proc finish {} {
  regenerate_bd_layout; validate_bd_design; save_bd_design
  add_files [make_wrapper -files [get_files system.bd] -top]
  set_property top system_wrapper [current_fileset]
  update_compile_order -fileset sources_1
}
proc dma_system {name top files mhz bits_in bits_out {params {}}} {
  new_project $name $files
  set_property -dict [list CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ $mhz CONFIG.PSU__USE__S_AXI_GP2 1] [get_bd_cells ps]
  create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma dma
  set mem_in  [expr {max(32,$bits_in)}]
  set mem_out [expr {max(32,$bits_out)}]
  set_property -dict [list CONFIG.c_include_sg 0 CONFIG.c_sg_length_width 26 CONFIG.c_sg_include_stscntrl_strm 0 \
    CONFIG.c_m_axis_mm2s_tdata_width $bits_in CONFIG.c_m_axi_mm2s_data_width $mem_in CONFIG.c_mm2s_burst_size [expr {$mem_in > 64 ? 64 : 128}] \
    CONFIG.c_s2mm_burst_size [expr {$mem_out > 64 ? 64 : 128}]] [get_bd_cells dma]
  create_bd_cell -type module -reference $top my
  if {$params ne ""} { set_property -dict $params [get_bd_cells my] }
  connect_bd_intf_net [get_bd_intf_pins dma/M_AXIS_MM2S] [get_bd_intf_pins my/s_axis]
  connect_bd_intf_net [get_bd_intf_pins my/m_axis] [get_bd_intf_pins dma/S_AXIS_S2MM]
  connect_axi /ps/M_AXI_HPM0_FPD /dma/S_AXI_LITE
  connect_axi /ps/M_AXI_HPM0_FPD /my/s_axi
  connect_axi /dma/M_AXI_MM2S /ps/S_AXI_HP0_FPD
  apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Clk_master Auto Clk_slave Auto Clk_xbar Auto Master /dma/M_AXI_S2MM Slave /ps/S_AXI_HP0_FPD ddr_seg Auto intc_ip Auto master_apm 0} [get_bd_intf_pins dma/M_AXI_S2MM]
  finish
}
