# Step 3: ring, vertical stripes on met4, horizontal stripes on met5, rails on met1
addRing -nets {VPWR VGND} -type core_rings -follow core -layer {top met5 bottom met5 left met4 right met4} -width 3 -spacing 2 -offset 3
if {$S(KEEP_PINS)} {
  # 5 um in front of the pins of every RAM: the supply may not use met4 here
  foreach r [dbGet -e top.insts.cell.name $RAM -p2] {
    lassign [lindex [dbGet $r.box] 0] x1 y1 x2 y2
    if {[dbGet $r.orient] eq "R0"} { set y2 $y1; set y1 [expr {$y1 - 5}] } else { set y1 $y2; set y2 [expr {$y2 + 5}] }
    createRouteBlk -box $x1 $y1 $x2 $y2 -layer met4 -pgnetonly -name keep_pins
  }
}
addStripe -nets {VPWR VGND} -layer met4 -direction vertical -width $S(STRIPE_W) -spacing 1.6 -set_to_set_distance $S(STRIPE_M4) -start_offset 10
addStripe -nets {VPWR VGND} -layer met5 -direction horizontal -width $S(STRIPE_W) -spacing 3.4 -set_to_set_distance $S(STRIPE_M5) -start_offset 10
sroute -nets {VPWR VGND} -connect {corePin blockPin} -blockPin useLef -allowJogging 1 -allowLayerChange 1 -layerChangeRange {met1 met5}
if {$S(KEEP_PINS)} { deleteRouteBlk -name keep_pins }
editTrim -nets {VPWR VGND}          ;# cut off the ends that lead nowhere

# The supply pins of the block: the longest met5 wire of each net
foreach net {VPWR VGND} {
  set best 0
  foreach w [dbGet [dbGet top.nets.name $net -p].sWires] {
    if {[dbGet $w.layer.name] ne "met5"} continue
    lassign [lindex [dbGet $w.box] 0] x1 y1 x2 y2
    if {$x2 - $x1 > $best} { set best [expr {$x2 - $x1}]; set box [list $x1 $y1 $x2 $y2] }
  }
  createPGPin $net -net $net -geom met5 {*}$box
}
verifyConnectivity -type special -noUnroutedNet -error 1000 -report rpt/power_connect.rpt
