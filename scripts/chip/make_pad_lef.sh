#!/bin/bash
# Copy the pad LEF and add the SYMMETRY lines it lacks. Without them Innovus does not rotate the pads.
set -e
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
mkdir -p "$TUT_ROOT/work/lib"
sed -E '/^[[:space:]]*SIZE .* BY /a\  SYMMETRY X Y R90 ;' "$IO/lef/sky130_ef_io.lef" > "$TUT_ROOT/work/lib/pads.lef"
echo "Wrote work/lib/pads.lef"
