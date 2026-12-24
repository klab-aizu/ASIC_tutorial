#!/bin/bash
# Copy the RAM timing file and raise its input transition limit from 0.04 ns to 0.5 ns.
# SKY130 cells cannot drive a routed net with a 0.04 ns edge. The RAM tables give the same
# delay and setup values for every input edge they list, so the limit is all that changes.
set -e
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
mkdir -p "$TUT_ROOT/work/lib"
sed -E 's/(max_transition[[:space:]]*:[[:space:]]*)0\.04;/\10.5;/' "$SRAM/lib/${RAM_NAME}_TT_1p8V_25C.lib" > "$RAM_LIB"
echo "Wrote $RAM_LIB"
