#!/bin/bash
# Synthesize the design at several clock periods and compare. Default: 20 6 4 3 2.5 ns
# The input and output delays stay at 20% of the period.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
[ -f "$RAM_LIB" ] || "$TUT_ROOT/scripts/setup/make_ram_lib.sh"
D=$TUT_ROOT/work/syn_sweep; P=${*:-20 6 4 3 2.5}
one() {
  mkdir -p "$D/$1"; cd "$D/$1" || return
  io=$(awk "BEGIN { print $1 * 0.2 }")
  sed -E "s/-period 20.0/-period $1/; s/(put_delay +)4.0/\1$io/" "$TUT_ROOT/design/constraints/uart_sram.sdc" > sweep.sdc
  sed 's#$ROOT/design/constraints/uart_sram.sdc#sweep.sdc#' "$TUT_ROOT/scripts/genus/synth.tcl" > synth.tcl
  genus -batch -files synth.tcl -log genus > run.out 2>&1 < /dev/null
}
# Three runs at a time: each one takes a licence that others may need
i=0; for p in $P; do one "$p" & i=$((i+1)); [ $((i % 3)) = 0 ] && wait; done; wait
printf "%-10s %-10s %-8s %-10s %s\n" "period ns" "slack ps" "cells" "area um2" "slowest path (without the RAM in the area)"
for p in $P; do
  r=$D/$p/rpt; [ -f "$r/timing.rpt" ] || { echo "$p failed, see $D/$p/run.out"; continue; }
  s=$(awk '/Slack:=/ { print $2; exit }' "$r/timing.rpt")
  from=$(awk '/Startpoint:/ { print $3; exit }' "$r/timing.rpt"); to=$(awk '/Endpoint:/ { print $3; exit }' "$r/timing.rpt")
  awk -v p="$p" -v s="$s" -v path="$from to $to" '/^timing_model/ { ram = $3 } /^total/ { n = $2; a = $3 }
    END { printf "%-10s %-10s %-8s %-10.0f %s\n", p, s, n, a - ram, path }' "$r/gates.rpt"
done
