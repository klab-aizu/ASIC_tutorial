#!/bin/bash
# Open a synthesized design in PrimeTime:   scripts/timing.sh labs/18_pipelining/dot_1.sv 10 [gui]
# If work/synth has no netlist for this design and this time limit yet, Genus makes it first.
# You get the prompt of PrimeTime, with the design, the clock and the cells already loaded. Leave it with exit.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
F=; T=10; GUI=; for a in "$@"; do case $a in gui) GUI=-gui;; *.sv) F=$a;; [0-9]*|.[0-9]*) T=$a;; *) F=;; esac; done
[ -f "$F" ] || { sed -n '2,4s/^# \?//p' "$0"; exit 2; }
. "$TUT_ROOT/scripts/lib/pt_db.sh"
N=$(basename "$F" .sv); D=$TUT_ROOT/work/synth/${N}_$T
[ -f "$D/netlist.v" ] && [ "$D/netlist.v" -nt "$F" ] || SYN=genus "$TUT_ROOT/scripts/synth.sh" "$F" "$T" || exit 1
cd "$D" || exit 1
export PT_TOP=$N PT_PERIOD=$T PT_NETLIST=netlist.v
exec pt_shell $GUI -file "$TUT_ROOT/scripts/lib/pt.tcl"
