# Name every net of the pad ring, so that the netlist describes what the ring really connects

# Core supplies and the I/O supplies that run around the ring
foreach p {VPWR VPB vccd1 VCCD VCCHIB} { globalNetConnect VCCD    -type pgpin -pin $p -inst * }
foreach p {VGND VNB vssd1 VSSD}        { globalNetConnect VSSD    -type pgpin -pin $p -inst * }
foreach p {VDDIO VSWITCH}              { globalNetConnect VDDIO   -type pgpin -pin $p -inst * }
foreach p {VDDIO_Q VSSIO VSSIO_Q VDDA VSSA} { globalNetConnect $p -type pgpin -pin $p -inst * }
globalNetConnect VCCD -type tiehi
globalNetConnect VSSD -type tielo

# Rectangle in chip coordinates of a shape given in the coordinates of the unrotated cell
proc chipRect {inst x1 y1 x2 y2} {
  set i [dbGet top.insts.name $inst -p]; lassign [lindex [dbGet $i.box] 0] a b c d
  switch [dbGet $i.orient] {
    R0   { return [list [expr {$a+$x1}] [expr {$b+$y1}] [expr {$a+$x2}] [expr {$b+$y2}]] }
    R90  { return [list [expr {$c-$y2}] [expr {$b+$x1}] [expr {$c-$y1}] [expr {$b+$x2}]] }
    R180 { return [list [expr {$c-$x2}] [expr {$d-$y2}] [expr {$c-$x1}] [expr {$d-$y1}]] }
    R270 { return [list [expr {$a+$y1}] [expr {$d-$x2}] [expr {$a+$y2}] [expr {$d-$x1}]] }
  }
}
# One chip pin on each bond pad
foreach {inst pin} {p_vccd1 VCCD_PAD p_vccd2 VCCD_PAD p_vssd1 VSSD_PAD p_vssd2 VSSD_PAD \
                    p_vddio VDDIO_PAD p_vssio VSSIO_PAD p_vdda VDDA_PAD p_vssa VSSA_PAD} {
  set port pad_[string range $inst 2 end]
  globalNetConnect $port -type pgpin -pin $pin -sinst $inst -override
  createPGPin $port -net $port -geom met5 {*}[chipRect $inst 20 110 55 157]
}
foreach n {clk rst_n rxd txd} {
  createPhysicalPin $n -net $n -layer met5 -rect [chipRect p_${n}_u_pad 20 125 65 168]
}
