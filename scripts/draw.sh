#!/bin/bash
# Draw a layout by hand in Magic:
#   draw.sh CELL                    open work/draw/CELL.mag, or start it
#   draw.sh CELL FILE.tcl           build the cell from the commands in a file, then open it
#   draw.sh check CELL [FILE.spice] without a window: DRC, GDS, and LVS against the circuit in the file
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
W=$TUT_ROOT/work/draw; mkdir -p "$W"
RC=$W/magicrc; echo "catch {source $PDK/libs.tech/magic/sky130A.magicrc}" > "$RC"
if [ "$1" = check ]; then
  C=$2; [ -f "$W/$C.mag" ] || { echo "work/draw/$C.mag does not exist. Save the cell in Magic first"; exit 1; }
  N=$3; [ -n "$N" ] && N=$(readlink -f "$N"); cd "$W" || exit 1
  printf 'load %s\nselect top cell\nbox grow c 1um\ndrc style drc(full)\ndrc euclidean on\ndrc check\ndrc catchup\nset n 0\nforeach {r b} [drc listall why] { puts "RULE [llength $b] x $r"; incr n [llength $b] }\nputs "RULE total: $n"\ngds write %s.gds\nquit -noprompt\n' "$C" "$C" > check.tcl
  magic -dnull -noconsole -rcfile "$RC" check.tcl < /dev/null 2>&1 | sed -n 's/^RULE /DRC: /p'
  [ -n "$N" ] && { echo "LVS:"; "$TUT_ROOT/scripts/lvs.sh" "$W/$C.gds" "$N" "$C"; }
  exit
fi
C=$1; [ -n "$C" ] || { sed -n '2,5s/^# \{0,1\}//p' "$0"; exit 1; }
F=$2; [ -n "$F" ] && F=$(readlink -f "$F"); cd "$W" || exit 1
if [ -n "$F" ]; then
  rm -f "$C.mag"; printf 'cellname create %s\nload %s\nsource %s\nselect top cell\nsave %s\nquit -noprompt\n' "$C" "$C" "$F" "$C" > build.tcl
  magic -dnull -noconsole -rcfile "$RC" build.tcl < /dev/null > build.log 2>&1
  [ -n "$NOWINDOW" ] && exit
fi
echo "Close the program with the command: quit"
magic -d X11 -rcfile "$RC" "$C"
