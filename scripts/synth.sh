#!/bin/bash
# Synthesize designs and print one line for each:
#   scripts/synth.sh labs/02_combinational/alu.sv            one design, with 10 ns for the longest path
#   scripts/synth.sh alu.sv 10 3 2                           the same design with three time limits
#   scripts/synth.sh a.sv b.sv W=8 W=16                      two designs, each with two values of the parameter W
#   scripts/synth.sh alu.sv gui                              open the schematic afterwards
# The top module has the name of the file. A line "// needs: x.sv" names files that belong to it.
# Results go to work/synth. Genus is used if it is installed, Yosys if not. SYN=yosys forces Yosys.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
FILES=; TIMES=; PARS=; export SYN_GUI=0
for a in "$@"; do case $a in
  gui) SYN_GUI=1;; *=*) PARS="$PARS $a";; *.sv) FILES="$FILES $a";;
  [0-9]*|.[0-9]*) TIMES="$TIMES $a";; *) echo "What is $a? See the first lines of scripts/synth.sh"; exit 2;; esac; done
[ -n "$FILES" ] || { sed -n '2,8s/^# \?//p' "$0"; exit 2; }
[ -d "$SC" ] || { echo "The standard cells are missing. Run scripts/setup/get_pdk.sh"; exit 2; }
RUNS=(); mkdir -p "$TUT_ROOT/work/synth"
for f in $FILES; do
  [ -f "$f" ] || { echo "There is no file $f"; exit 2; }
  D=$(cd "$(dirname "$f")" && pwd); L=$D/$(basename "$f")
  for n in $(sed -n 's#^// needs:##p' "$f" | tr -d '\r'); do L="$L $D/$n"; done
  for p in ${PARS:--}; do for t in ${TIMES:-10}; do RUNS+=("${#RUNS[@]}|$(basename "$f" .sv)|$t|$p|$L;"); done; done
done
[ -n "$SYN" ] || { command -v genus > /dev/null && SYN=genus || SYN=yosys; }
HERE=$PWD; cd "$TUT_ROOT/work/synth" || exit 1
exec 9> lock; command -v flock > /dev/null && { flock -n 9 || { echo "Another synthesis is still running in work/synth. Wait for it."; exit 1; }; }
rm -f table.txt row_*.txt run_*.log
if [ $SYN = genus ] && [ $SYN_GUI = 1 ]; then SYN_RUNS=${RUNS[0]} exec genus -gui -files "$TUT_ROOT/scripts/lib/genus.tcl" -log gui; fi
one() { # number of this worker: it does every third run. Three at a time, because each Genus takes a licence.
  local r=; for ((i = $1; i < ${#RUNS[@]}; i += 3)); do r="$r${RUNS[i]}"; done; [ -n "$r" ] || return
  if [ $SYN = genus ]; then SYN_RUNS=$r genus -batch -files "$TUT_ROOT/scripts/lib/genus.tcl" -log "genus_$1" > "run_$1.log" 2>&1 < /dev/null
  else SYN_RUNS=$r python3 "$TUT_ROOT/scripts/lib/yosys.py" > "run_$1.log" 2>&1 < /dev/null; fi; }
for w in 0 1 2; do one $w & done; wait
printf "%-18s %-8s %8s %10s %10s %7s %6s\n" design param "limit ns" "area um2" "delay ns" cells FFs > table.txt
for ((i = 0; i < ${#RUNS[@]}; i++)); do cat "row_$i.txt" >> table.txt 2>/dev/null || BAD=1; done
cat table.txt
[ -z "$BAD" ] || { grep -h -m4 -i 'error' run_*.log; echo "Synthesis failed, see work/synth/run_*.log"; exit 1; }
cd "$HERE" || exit 1
# An exercise may set limits:  // budget: 500 um2, 9 ns, limit 10 ns
# They are made for Genus. Yosys gets 70% more, because its results are larger and slower.
B=0; M=1; [ $SYN = yosys ] && M=1.7
for f in $FILES; do
  read -r A D T <<< "$(sed -n 's#^// budget: \([0-9.]*\) um2, \([0-9.]*\) ns, limit \([0-9.]*\) ns.*#\1 \2 \3#p' "$f")"
  [ -n "$A" ] || continue
  awk -v n="$(basename "$f" .sv)" -v A="$A" -v D="$D" -v T="$T" -v M=$M '$1 == n && $3 == T { seen = 1; A *= M; D *= M; ok = ($4 <= A && $5 <= D)
    printf "BUDGET: %s   area %s of %s um2, delay %s of %s ns\n", ok ? "PASS" : "FAIL", $4, A, $5, D; if (!ok) bad = 1 }
    END { if (!seen) printf "The budget of %s is for a limit of %s ns. Run it with that limit.\n", n, T; exit bad }' "$TUT_ROOT/work/synth/table.txt" || B=1
done
exit $B
