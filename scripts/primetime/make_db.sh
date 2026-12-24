#!/bin/bash
# Convert the .lib files of the cells and the RAM to .db for PrimeTime. Does nothing if they exist.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
[ -f "$TUT_ROOT/work/db/ram_TT.db" ] && exit 0
[ -f "$RAM_LIB" ] || "$TUT_ROOT/scripts/setup/make_ram_lib.sh"
mkdir -p "$TUT_ROOT/work/db"; cd "$TUT_ROOT/work/db" || exit 1
lc_shell -f "$TUT_ROOT/scripts/primetime/make_db.tcl" > lc.log 2>&1 < /dev/null
grep -q "^LC_DONE" lc.log || { echo "Library Compiler failed. See work/db/lc.log"; exit 1; }
