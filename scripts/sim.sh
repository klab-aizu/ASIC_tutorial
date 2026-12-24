#!/bin/bash
# Simulate one design with its testbench:   scripts/sim.sh labs/02_combinational/alu.sv [gui] [+name=value]
# The testbench of alu.sv is tb_alu.sv in the same folder. A line "// needs: a.sv b.sv" in the
# design or the testbench names other files of that folder that are compiled as well.
# ModelSim is used if it is installed, Icarus Verilog if not. SIM=iverilog forces Icarus.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
F=; ARGS=; GUI=; for a in "$@"; do case $a in gui) GUI=1;; +*) ARGS="$ARGS $a";; *) F=$a;; esac; done
[ -f "$F" ] || { echo "Usage: scripts/sim.sh labs/.../design.sv [gui] [+name=value]"; exit 2; }
D=$(cd "$(dirname "$F")" && pwd); N=$(basename "$F" .sv); N=${N#tb_}; TB=$D/tb_$N.sv
[ -f "$TB" ] || { echo "There is no testbench $TB"; exit 2; }
[ -f "$D/$N.sv" ] && FILES="$D/$N.sv" || FILES=
for n in $(cat $FILES "$TB" | sed -n 's#^// needs:##p' | tr -d '\r'); do case " $FILES " in *" $D/$n "*) ;; *) FILES="$FILES $D/$n";; esac; done
W=$TUT_ROOT/work/sim/$N; mkdir -p "$W"; cd "$W" || exit 1
[ -n "$SIM" ] || { command -v vsim > /dev/null && SIM=vsim || SIM=iverilog; }
if [ $SIM = vsim ]; then
  [ -d work ] || vlib work > /dev/null
  vlog -quiet -sv -timescale 1ns/1ps $FILES "$TB" || exit 1
  if [ -n "$GUI" ]; then
    [ -f "$D/wave_$N.do" ] && WAVE="do $D/wave_$N.do" || WAVE="add wave /tb_$N/*"
    exec vsim -gui -onfinish stop -voptargs=+acc "work.tb_$N" $ARGS -do "$WAVE; run -all; wave zoom full"
  fi
  vsim -c -quiet "work.tb_$N" $ARGS -do "run -all; quit -f" > sim.log 2>&1
  grep '^# ' sim.log | sed 's/^# //' | grep -v '^\(20[0-9][0-9]\.[0-9a-z]*$\|vsim\|Start time\|End time\|run -all\|quit\|Loading\|//\|\*\* Note: \$finish\|   Time:.*Iteration\|Errors: 0\|\*\* Note: (vsim-\)'
else
  echo '`timescale 1ns/1ps' > ts.sv; TOP="-s tb_$N"
  if [ -n "$GUI" ]; then
    echo "module dump; initial begin \$dumpfile(\"wave.vcd\"); \$dumpvars(0, tb_$N); end endmodule" >> ts.sv; TOP="$TOP -s dump"
  fi
  iverilog -g2012 -o "$N.vvp" $TOP ts.sv $FILES "$TB" 2>&1 | grep -v 'sorry: constant selects'; [ "${PIPESTATUS[0]}" = 0 ] || exit 1
  vvp -n "$N.vvp" $ARGS | tee sim.log | grep -v '\$finish called\|^VCD info'
  [ -n "$GUI" ] && gtkwave wave.vcd
fi
! grep -q "RESULT: FAIL\|\*\* Error\|\*\* Fatal" sim.log
