# All settings of the flow, with their normal values. You can change each of them for one run:
#   pnr.sh run NAME SETTING=value ...
proc setting {name value} {
  global S
  set S($name) [expr {[info exists ::env(SET_$name)] ? $::env(SET_$name) : $value}]
}
set DESIGN $env(DESIGN); set SC $env(SC); set RAM $env(RAM_NAME); set CELL sky130_fd_sc_hd__

# Floorplan (um)
if {$DESIGN eq "dot4"} {
  setting CORE_W 540
  setting CORE_H 960
  setting MACROS stacked      ;# stacked, side, wrong, corner
  setting PIN_SIDE Left
} else {
  setting CORE_W 220
  setting CORE_H 220
  setting MACROS none
  setting PIN_SIDE Left
}
setting MARGIN 16             ;# from the core to the edge, room for the ring
setting HALO 8                ;# space around a RAM where no cell may stand
setting BLOCKAGE none         ;# none, or the density in percent of a soft area near the RAM pins

# Power
setting STRIPE_M4 40          ;# distance between two pairs of vertical stripes
setting STRIPE_M5 40          ;# the same for the horizontal ones
setting STRIPE_W 1.6
setting KEEP_PINS yes         ;# no stripes right in front of the RAM pins

# Placement
setting MAX_DENSITY none      ;# the highest local density, 0 to 1
setting CONGESTION auto       ;# auto, high
setting EFFORT high           ;# how hard optDesign works

# Clock
setting CLOCK_TREE yes        ;# no: the clock wire goes straight to all flip-flops
setting TARGET_SKEW auto
setting USEFUL_SKEW no
setting HOLD_FIX yes
setting PERIOD none           ;# another clock period in ns

# Routing
setting SI yes                ;# does the router avoid long parallel wires?
setting ANTENNA yes           ;# repair antenna errors
setting TOP_LAYER met5
setting RC $env(TUT_ROOT)/scripts/flow/sky130.captbl

# Finish
setting FILL no               ;# metal without a function in the empty places

proc note {text} { puts "\n@@@ $text" }
