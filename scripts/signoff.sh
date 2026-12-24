#!/bin/bash
# Check the timing of a finished layout with PrimeTime in all three corners.
#   signoff.sh NAME [derate=PERCENT]     NAME is a run of pnr.sh that has finished step 7
#   signoff.sh path NAME CORNER          the slowest path (slow, cold) or the most critical hold path (fast)
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
if [ "$1" = path ]; then f=$TUT_ROOT/work/signoff/$2/$3.path; [ -f "$f" ] && cat "$f" || echo "There is no report $f. Run signoff.sh $2 first"; exit; fi
NAME=$1; OUT=$TUT_ROOT/work/pnr/$NAME/out; [ -n "$NAME" ] || { sed -n '2,4s/^# \{0,1\}//p' "$0"; exit 1; }
ls "$OUT"/*.spef > /dev/null 2>&1 || { echo "There is no finished run $NAME"; exit 1; }
for t in pt_shell lc_shell; do command -v $t > /dev/null || { echo "$t is not in PATH. Check scripts/setup/site.sh"; exit 1; }; done
export DERATE=0; case $2 in derate=*) DERATE=${2#derate=} ;; esac
DB=$TUT_ROOT/work/db; mkdir -p "$DB" "$TUT_ROOT/work/signoff/$NAME"

# PrimeTime reads libraries only in its own format. Library Compiler makes it, once.
mkdb() { [ -f "$DB/$2.db" ] && return; echo "Preparing $2 (only the first time)"
  ( cd "$DB" && printf 'read_lib %s\nwrite_lib [lindex [get_object_name [get_libs *]] 0] -format db -output new_%s.db\nexit\n' "$1" "$2" > "$2.tcl"
    lc_shell -f "$2.tcl" > "$2.log" 2>&1 < /dev/null; mv "new_$2.db" "$2.db" 2>/dev/null ) || { echo "lc_shell failed, see work/db/$2.log"; exit 1; }; }
for l in ss_100C_1v60 ss_n40C_1v60 ff_n40C_1v95; do mkdb "$SC/lib/sky130_fd_sc_hd__$l.lib" $l; done
[ -f "$RAM_LIB" ] && mkdb "$RAM_LIB" ram

export RUN=$TUT_ROOT/work/pnr/$NAME DB TOP; TOP=$(basename "$(ls "$OUT"/*.gds)" .gds)
cd "$TUT_ROOT/work/signoff/$NAME" || exit 1
printf "%-6s %-14s %-6s %10s %10s %8s %18s\n" corner cells wires "slack ns" "sum ns" failing "nets without wire"
for c in "slow ss_100C_1v60 slow max" "cold ss_n40C_1v60 cold max" "fast ff_n40C_1v95 cold min"; do
  read -r C LIB SPEF TYPE <<< "$c"; export C LIB SPEF TYPE
  pt_shell -f "$TUT_ROOT/scripts/verify/signoff.tcl" > "$C.log" 2>&1 < /dev/null
  if grep -qE "^(Error|STOP)" "$C.log"; then echo "$C: something is wrong, see work/signoff/$NAME/$C.log"; grep -m3 -E "^(Error|STOP)" "$C.log"; continue; fi
  grep "^RESULT" "$C.log" | sed 's/^RESULT //' || { echo "PrimeTime stopped. See work/signoff/$NAME/$C.log"; exit 1; }
done
