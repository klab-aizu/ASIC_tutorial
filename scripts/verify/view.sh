#!/bin/bash
# Open a layout in KLayout: view.sh [FILE.gds] [drc]. "drc" also opens the list of DRC errors.
# "edit" lets you change the layout.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
FILE=$TUT_ROOT/work/pnr/out/uart_sram.gds; OPT=; DRC=
for a in "$@"; do case $a in drc) DRC="-m $TUT_ROOT/work/drc/drc.lyrdb";; edit) OPT="$OPT -e";; *) FILE=$a;; esac; done
[ -f "$FILE" ] || { echo "No such file: $FILE"; exit 1; }
klayout $OPT -nn "$PDK/libs.tech/klayout/tech/sky130A.lyt" -l "$PDK/libs.tech/klayout/tech/sky130A.lyp" "$FILE" $DRC
