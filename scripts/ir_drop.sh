#!/bin/bash
# Calculate the voltage drop in the power grid of a run: ir_drop.sh NAME [STEP] [feed=ring] [ma=TOTAL]
#   feed=pin   the current comes in at the supply pin of the block (normal)
#   feed=ring  the current comes in everywhere on the ring
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
D=$TUT_ROOT/work/pnr/$1; [ -d "$D/db" ] || { echo "There is no run $1"; exit 1; }
STEP=7; FEED=feed=pin; for a in "${@:2}"; do case $a in [1-7]) STEP=$a;; feed=*) FEED=$a;; esac; done
cd "$D" || exit 1; mkdir -p ir; db=$(ls -d db/${STEP}_*.enc.dat 2>/dev/null); [ -n "$db" ] || { echo "Step $STEP is not saved"; exit 1; }
if [ "$(cat ir/from 2>/dev/null)" != "$STEP" ] || [ "$db" -nt ir/from ]; then
  n=$(ls "$db" | sed -n 's/\.v\.gz$//p' | head -1)
  { echo "restoreDesign $db $n"; cat "$TUT_ROOT/scripts/power/dump.tcl"; } > ir/dump.tcl
  innovus -nowin -batch -files ir/dump.tcl -log ir/innovus > ir/run.out 2>&1 < /dev/null
  grep -q DUMP_DONE ir/run.out || { echo "Innovus stopped. See work/pnr/$1/ir/run.out"; exit 1; }
  echo "$STEP" > ir/from
fi
for n in VPWR VGND; do python3 "$TUT_ROOT/scripts/power/ir_drop.py" ir $n 1.6 $FEED; done
