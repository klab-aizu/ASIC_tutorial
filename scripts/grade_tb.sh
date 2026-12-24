#!/bin/bash
# Test a testbench:   scripts/grade_tb.sh labs/09_testbenches/ex/tb_updown.sv
# It has to pass with the correct design, and to fail with every version in bugs_updown.sv.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
TB=$1; [ -f "$TB" ] || { sed -n '2,3s/^# //p' "$0"; exit 2; }
D=$(dirname "$TB"); N=$(basename "$TB" .sv); N=${N#tb_}; BUGS=$D/bugs_$N.sv
[ -f "$BUGS" ] || { echo "There is no $BUGS"; exit 2; }
OUT=$("$TUT_ROOT/scripts/sim.sh" "$TB")
if ! grep -q "RESULT: PASS" <<< "$OUT"; then echo "$OUT" | tail -n 8; echo "GRADE: the correct design must pass first"; exit 1; fi
echo "correct design: passes"
n=$(grep -o 'B [!=]= [0-9]*' "$BUGS" | grep -o '[0-9]*$' | sort -n | tail -n 1); found=0
for b in $(seq 1 "$n"); do
  if SIM_BUG=$b "$TUT_ROOT/scripts/sim.sh" "$TB" | grep -q "RESULT: PASS"; then echo "bug $b: not found"; else echo "bug $b: found"; found=$((found + 1)); fi
done
echo "GRADE: $found of $n bugs found"
[ "$found" = "$n" ]
