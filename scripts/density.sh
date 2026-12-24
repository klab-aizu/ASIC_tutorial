#!/bin/bash
# How much of each metal layer is covered: density.sh NAME
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
export GDS=$(ls "$TUT_ROOT/work/pnr/$1/out/"*.gds 2>/dev/null); [ -n "$GDS" ] || { echo "There is no layout for $1. Finish step 7 first"; exit 1; }
export TOP=$(basename "$GDS" .gds)
QT_QPA_PLATFORM=offscreen klayout -b -r "$TUT_ROOT/scripts/verify/density.py"
