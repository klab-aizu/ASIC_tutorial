# Build the pad ring. Every cell is placed by coordinate so that all outer edges line up:
# the signal pads are 13 um deeper than the power pads, and the supply rails only meet if the
# outer edges do.
set W 1064; set H 984                         ;# chip size in um
set SIG sky130_ef_io__gpiov2_pad_wrapped      ;# 80 x 210.965
set CONN sky130_ef_io__connect_vcchib_vccd_and_vswitch_vddio_slice_20um
proc pwr {n} { return sky130_ef_io__${n}_clamped_pad }

# Each side: {instance cell}. "conn" ties VCCHIB to VCCD and VSWITCH to VDDIO.
set ringSide(left)   [list "p_rst_n_u_pad $SIG" "p_clk_u_pad $SIG" "conn_l $CONN" "p_rxd_u_pad $SIG"]
set ringSide(bottom) [list "p_vccd1 [pwr vccd_lvc]" "conn_b $CONN" "p_vssd1 [pwr vssd_lvc]" "p_vddio [pwr vddio_hvc]"]
set ringSide(right)  [list "p_vssio [pwr vssio_hvc]" "p_txd_u_pad $SIG" "conn_r $CONN" "p_vdda [pwr vdda_hvc]"]
set ringSide(top)    [list "p_vssa [pwr vssa_hvc]" "p_vccd2 [pwr vccd_lvc]" "conn_t $CONN" "p_vssd2 [pwr vssd_lvc]"]
# Free length between the corner cells: start and end coordinate. A corner is 200 x 204 um.
array set ringSpan [list left {204 784} right {200 780} bottom {200 860} top {204 864}]

proc put {inst cell s pos} {
  global W H
  set w [dbGet [dbGet head.libCells.name $cell -p].size_x]; set h [dbGet [dbGet head.libCells.name $cell -p].size_y]
  switch $s {
    left   { set x 0;              set y $pos;           set o R90 }
    right  { set x [expr {$W-$h}]; set y $pos;           set o R270 }
    bottom { set x $pos;           set y 0;              set o R180 }
    top    { set x $pos;           set y [expr {$H-$h}]; set o R0 }
  }
  if {[dbGet top.insts.name $inst] eq "0x0"} { addInst -physical -cell $cell -inst $inst }
  placeInstance $inst $x $y $o -fixed
}
proc cellw {cell} { return [expr {round([dbGet [dbGet head.libCells.name $cell -p].size_x])}] }

set nf 0
foreach s {left bottom right top} {
  lassign $ringSpan($s) pos end
  set used 0; foreach p $ringSide($s) { incr used [cellw [lindex $p 1]] }
  set free [expr {$end - $pos - $used}]; set gaps [expr {[llength $ringSide($s)] + 1}]
  for {set i 0} {$i < $gaps} {incr i} {
    # split the free length into equal gaps and fill each one with spacer cells
    set g [expr {($free * ($i+1)) / $gaps - ($free * $i) / $gaps}]
    foreach f {20 10 5 1} { while {$g >= $f} {
      put iofill_[incr nf] sky130_ef_io__com_bus_slice_${f}um $s $pos; incr pos $f; incr g -$f } }
    if {$i < [llength $ringSide($s)]} { lassign [lindex $ringSide($s) $i] inst cell; put $inst $cell $s $pos; incr pos [cellw $cell] }
  }
  if {$pos != $end} { error "side $s ends at $pos, not $end" }
}
foreach {n x y o} [list tr [expr {$W-200}] [expr {$H-204}] R0  tl 0 [expr {$H-200}] R90  bl 0 0 R180  br [expr {$W-204}] 0 R270] {
  addInst -physical -cell sky130_ef_io__corner_pad -inst corner_$n
  placeInstance corner_$n $x $y $o -fixed
}
puts "PADRING_DONE, $nf spacers"
