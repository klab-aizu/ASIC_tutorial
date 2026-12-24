#!/bin/bash
# Open a layout in KLayout: view.sh NAME or FILE.gds [drc] [edit]
#   drc   also open the list of errors that drc.sh has found
#   edit  allow changes
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
F=$1; [ -f "$F" ] || F=$(ls "$TUT_ROOT/work/pnr/$1/out/"*.gds 2>/dev/null)
[ -f "$F" ] || { echo "No layout: $1"; exit 1; }
O=; M=; for a in "${@:2}"; do case $a in
  drc) M=$TUT_ROOT/work/drc/$1/drc.lyrdb; [ -f "$M" ] || M=$TUT_ROOT/work/drc/$(basename "$1" .gds)/drc.lyrdb; M="-m $M" ;; edit) O=-e ;; esac; done
klayout $O -nn "$PDK/libs.tech/klayout/tech/sky130A.lyt" -l "$PDK/libs.tech/klayout/tech/sky130A.lyp" "$F" $M
