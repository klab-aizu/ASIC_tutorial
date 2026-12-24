#!/bin/bash
# Simulate one design with its testbench:   scripts/sim.sh labs/02_combinational/alu.sv [gui] [+name=value]
# The testbench of alu.sv is tb_alu.sv in the same folder. A line "// needs: a.sv b.sv" in the
# design or the testbench names other files of that folder that are compiled as well.
# "// testbench: tb_x.sv" in the design names a testbench with another name. If there is a gen_alu.py,
# it runs first, and the testbench finds its output in vectors.txt.
# ModelSim is used if it is installed, Icarus Verilog if not. SIM=iverilog forces Icarus.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
F=; ARGS=; GUI=; for a in "$@"; do case $a in gui) GUI=1;; +*) ARGS="$ARGS $a";; *) F=$a;; esac; done
[ -f "$F" ] || { echo "Usage: scripts/sim.sh labs/.../design.sv [gui] [+name=value]"; exit 2; }
D=$(cd "$(dirname "$F")" && pwd); N=$(basename "$F" .sv); N=${N#tb_}; TB=$D/tb_$N.sv
T=$(sed -n 's#^// testbench: *\([^ ]*\)\.sv.*#\1#p' "$F" | tr -d '\r'); [ -n "$T" ] && TB=$D/$T.sv; TOP=$(basename "$TB" .sv)
[ -f "$TB" ] || { echo "There is no testbench $TB"; exit 2; }
[ -f "$D/$N.sv" ] && FILES="$D/$N.sv" || FILES=; DEF=
if [ -n "$SIM_BUG" ]; then FILES="$D/bugs_$N.sv"; DEF="+define+BUG=$SIM_BUG"; fi       # for grade_tb.sh
for n in $(cat $FILES "$TB" | sed -n 's#^// needs:##p' | tr -d '\r'); do case " $FILES " in *" $D/$n "*) ;; *) FILES="$FILES $D/$n";; esac; done
W=$TUT_ROOT/work/sim/$N; mkdir -p "$W"; cd "$W" || exit 1
if [ -f "$D/gen_$N.py" ]; then
  for PY in python3 python none; do $PY -c pass > /dev/null 2>&1 && break; done
  $PY "$D/gen_$N.py" > vectors.txt || { echo "gen_$N.py failed. It needs Python."; exit 1; }
fi
[ -n "$SIM" ] || { command -v vsim > /dev/null && SIM=vsim || SIM=iverilog; }
if [ $SIM = vsim ]; then
  [ -d work ] || vlib work > /dev/null
  vlog -quiet -sv -timescale 1ns/1ps $DEF $FILES "$TB" || exit 1
  if [ -n "$GUI" ]; then
    [ -f "$D/wave_${TOP#tb_}.do" ] && WAVE="do $D/wave_${TOP#tb_}.do" || WAVE="add wave /$TOP/*"
    exec vsim -gui -onfinish stop -voptargs=+acc "work.$TOP" $ARGS -do "$WAVE; run -all; wave zoom full"
  fi
  vsim -c -quiet "work.$TOP" $ARGS -do "run -all; quit -f" > sim.log 2>&1
  grep '^# ' sim.log | sed 's/^# //' | grep -v '^\(20[0-9][0-9]\.[0-9a-z]*$\|vsim\|Start time\|End time\|run -all\|quit\|Loading\|//\|\*\* Note: \$finish\|   Time:.*Iteration\|Errors: 0\|\*\* Note: (vsim-\)'
else
  echo '`timescale 1ns/1ps' > ts.sv; S="-s $TOP"
  if [ -n "$GUI" ]; then
    echo "module dump; initial begin \$dumpfile(\"wave.vcd\"); \$dumpvars(0, $TOP); end endmodule" >> ts.sv; S="$S -s dump"
  fi
  iverilog -g2012 -o "$N.vvp" ${DEF/+define+/-D} $S ts.sv $FILES "$TB" 2>&1 | grep -v 'sorry: constant selects'; [ "${PIPESTATUS[0]}" = 0 ] || exit 1
  vvp -n "$N.vvp" $ARGS | tee sim.log | grep -v '\$finish called\|^VCD info'
  [ -n "$GUI" ] && gtkwave wave.vcd
fi
! grep -q "RESULT: FAIL\|\*\* Error\|\*\* Fatal" sim.log
