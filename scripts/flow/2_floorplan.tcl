# Step 2: the size of the core, the RAMs, the pins, the cells that every row needs
floorPlan -site unithd -s $S(CORE_W) $S(CORE_H) $S(MARGIN) $S(MARGIN) $S(MARGIN) $S(MARGIN)

# A RAM is 479.78 x 397.5 um. The pins of port 0 are at its lower edge (R0) or upper edge (MX).
set x0 [expr {$S(MARGIN) + 30}]; set y0 [expr {$S(MARGIN) + 14}]
set top [expr {$S(MARGIN) + $S(CORE_H) - 397.5 - 14}]
switch $S(MACROS) {
  stacked { set place [list u_ram_w $x0 $top R0  u_ram_x $x0 $y0 MX] }
  wrong   { set place [list u_ram_w $x0 $top MX  u_ram_x $x0 $y0 R0] }
  side    { set place [list u_ram_w $x0 $top R0  u_ram_x [expr {$x0 + 510}] $top R0] }
  default { set place {} }
}
foreach {name x y o} $place {
  placeInstance $name $x $y $o -fixed
  addHaloToBlock $S(HALO) $S(HALO) $S(HALO) $S(HALO) $name
}
if {$S(BLOCKAGE) ne "none"} {
  # A soft area next to each RAM: only so many percent may be filled with cells
  foreach {name x y o} $place {
    if {$o eq "R0"} { set b [list $x [expr {$y - $S(HALO) - 20}] [expr {$x + 480}] [expr {$y - $S(HALO)}]]
    } else          { set b [list $x [expr {$y + 397.5 + $S(HALO)}] [expr {$x + 480}] [expr {$y + 397.5 + $S(HALO) + 20}]] }
    createPlaceBlockage -type partial -density $S(BLOCKAGE) -box $b -name soft_$name
  }
}

# The pins of the block, in the middle of one side
set pins [dbGet top.terms.name]
editPin -pin $pins -side $S(PIN_SIDE) -layer [expr {$S(PIN_SIDE) in {Left Right} ? "met3" : "met2"}] \
  -spreadType center -spacing 2.72 -fixedPin 1 -snap TRACK

addEndCap -preCap ${CELL}decap_3 -postCap ${CELL}decap_3 -prefix ENDCAP
addWellTap -cell ${CELL}tapvpwrvgnd_1 -cellInterval 26 -checkerBoard -prefix WELLTAP
