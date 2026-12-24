#!/bin/bash
# Check that everything the course needs is there.
#   check.sh            tools, PDK and display (2 seconds)
#   check.sh licence    also start each commercial tool once, to see whether it gets a licence
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
bad=0
line() { printf "%-6s %-18s %s\n" "$1" "$2" "$3"; [ "$1" = ok ] || bad=1; }
tool() { if command -v "$1" > /dev/null; then line ok "$1" "$2"; else line MISS "$1" "$3"; fi; }
tool innovus  "place and route" "check site.sh"
tool pt_shell "timing, session 28" "check site.sh"
tool lc_shell "timing libraries, session 28" "check site.sh"
tool magic    "layout and DRC" "see the setup guide"
tool netgen   "LVS" "see the setup guide"
tool klayout  "layout" "see the setup guide"
tool python3  "small scripts" "see the setup guide"
for d in sky130_fd_sc_hd sky130_sram_macros sky130_fd_pr; do
  if [ -d "$PDK/libs.ref/$d" ]; then line ok "$d" "PDK library"; else line MISS "$d" "run scripts/setup/get_pdk.sh"; fi
done
if [ -f "$RAM_LIB" ]; then line ok "RAM timing" "library prepared"; else line MISS "RAM timing" "run scripts/setup/make_ram_lib.sh"; fi
if [ -n "$DISPLAY" ] && timeout 5 xset q > /dev/null 2>&1; then line ok display "windows can open"; else line MISS display "no screen for windows. Use VNC or ssh -X"; fi
free=$(df -Pk "$TUT_ROOT" | awk 'NR==2 { printf "%d", $4 / 1048576 }')
if [ "$free" -ge 10 ]; then line ok disk "$free GB free"; else line MISS disk "only $free GB free, 10 GB needed"; fi
if [ "$1" = licence ]; then
  T=$(mktemp -d); cd "$T" || exit 1
  start() { local n=$1; shift; if timeout 100 "$@" > "$n.log" 2>&1 < /dev/null; then line ok "$n" "started, licence found"; else line MISS "$n" "did not start:"; grep -m3 -i "licen\|error" "$n.log"; false; fi; }
  start innovus innovus -nowin -batch -execute exit & a=$!; start pt_shell pt_shell -x exit & b=$!
  for p in $a $b; do wait $p || bad=1; done
  cd /; rm -rf "$T"
fi
[ $bad = 0 ] && echo "Everything is ready." || echo "Fix the lines marked MISS."
exit $bad
