# Runs the steps FROM to TO. Called by pnr.sh
source $env(FLOW)/settings.tcl
file mkdir rpt out db
set steps {1_import 2_floorplan 3_power 4_place 5_clock 6_route 7_finish}
if {$env(FROM) > 1} {
  set prev [lindex $steps [expr {$env(FROM) - 2}]]
  restoreDesign $env(BASE)/db/$prev.enc.dat $DESIGN
  setMultiCpuUsage -localCpu 4
  setDesignMode -topRoutingLayer $S(TOP_LAYER)
}
for {set step_no $env(FROM)} {$step_no <= $env(TO)} {incr step_no} {
  set step [lindex $steps [expr {$step_no - 1}]]
  set step_start [clock seconds]
  note "step $step"
  source $env(FLOW)/$step.tcl
  saveDesign db/$step.enc
  note "done $step [expr {[clock seconds] - $step_start}]"
}
note "FLOW_DONE"
