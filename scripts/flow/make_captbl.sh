#!/bin/bash
# Calculates the wire capacitances of SKY130 for Innovus. The result, sky130.captbl, is already in this folder.
# Heights, thicknesses and resistances are those of the open technology file of Magic (sky130A.tech).
# We describe everything between the wires as one material with a constant of 4.0. The real chip has thin layers
# of other materials in between, so the numbers are good for learning and not for a real signoff.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
mkdir -p "$TUT_ROOT/work/captbl"; cd "$TUT_ROOT/work/captbl" || exit 1
wire() { printf 'conductor "%s" {\n min_spacing %s\n min_width %s\n height %s\n thickness %s\n resistivity %s\n gate_forming_layer %s\n}\n' "$@"; }
via()  { printf 'via "%s" {\n top_layer "%s"\n bottom_layer "%s"\n contact_resistance %s\n}\n' "$@"; }
{ printf 'process "SKY130" {\n background_dielectric_constant 4.0\n}\nwell nwell {}\nwell pwell {}\ndiffusion "NSD" {\n thickness 0.12\n resistivity 120\n}\ndiffusion "PSD" {\n thickness 0.12\n resistivity 197\n}\n'
  # Innovus counts li1 as the first layer, so M1 is li1 and M6 is met5
  #    name space width height thickness ohm/square
  wire poly 0.21 0.15 0.3262 0.18  48.2   true
  wire M1   0.17 0.17 0.9361 0.10  12.8   false
  wire M2   0.14 0.14 1.3761 0.36  0.125  false
  wire M3   0.14 0.14 2.0061 0.36  0.125  false
  wire M4   0.30 0.30 2.7861 0.845 0.047  false
  wire M5   0.30 0.30 4.0211 0.845 0.047  false
  wire M6   1.60 1.60 5.3711 1.26  0.0285 false
  printf 'dielectric "all" {\n conformal FALSE\n height 0.00\n thickness 12.0\n dielectric_constant 4.0\n}\n'
  via licon M1 poly 152
  via mcon M2 M1 9.3
  via via  M3 M2 4.5
  via via2 M4 M3 3.41
  via via3 M5 M4 3.41
  via via4 M6 M5 0.38
} > sky130.ict
echo 'setMultiCpuUsage -localCpu 8; generateCapTbl -ict sky130.ict -output sky130.captbl; exit' > run.tcl
innovus -nowin -batch -files run.tcl > run.out 2>&1 < /dev/null
ls -l sky130.captbl
