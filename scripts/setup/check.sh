#!/bin/bash
# Check that everything the tutorial needs is there.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
bad=0
line() { printf "%-5s %-16s %s\n" "$1" "$2" "$3"; [ "$1" = MISS ] && bad=1; }
has() { command -v "$1" > /dev/null; }
if has vsim; then line ok simulator ModelSim; elif has iverilog; then line ok simulator "Icarus Verilog (free)"; else line MISS simulator "neither vsim nor iverilog found. Check site.sh"; fi
if has genus; then line ok synthesis Genus; elif has yosys || has yowasp-yosys; then line ok synthesis "Yosys (free)"; else line MISS synthesis "neither genus nor yosys found. Check site.sh"; fi
if has pt_shell && has lc_shell; then line ok "timing, power" PrimeTime; else line note "timing, power" "no PrimeTime. Only power.sh and timing.sh need it, from session 17 on"; fi
if [ -d "$SC/lib" ]; then line ok "standard cells" "SKY130, high density"; else line MISS "standard cells" "run scripts/setup/get_pdk.sh"; fi
if [ -n "$DISPLAY" ]; then line ok display "$DISPLAY"; else line note display "no screen. Only the commands with gui need one"; fi
[ $bad = 0 ] && echo "Everything is ready." || echo "Fix the lines marked MISS."
exit $bad
