#!/bin/bash
# Check that everything the tutorial needs is there.
#   check.sh            tools, PDK and display (2 seconds)
#   check.sh licence    also start each commercial tool once, to see whether it gets a licence
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
bad=0
line() { printf "%-6s %-16s %s\n" "$1" "$2" "$3"; [ "$1" = ok ] || [ "$1" = later ] || bad=1; }
tool() { # command, chapters, what to do if it is missing
  if command -v "$1" > /dev/null; then line ok "$1" "chapter $2"; else line "$4" "$1" "not found, needed in chapter $2. $3"; fi; }
tool vsim     "1, 4, 5 and 6" "Check site.sh" MISS
tool genus    "2, 5 and 6"    "Check site.sh" MISS
tool innovus  "3, 5 and 6"    "Check site.sh" MISS
tool magic    "4 and 6"       "Installed in chapter 4" later
tool netgen   "4 and 6"       "Installed in chapter 4" later
tool klayout  "4 and 6"       "Installed in chapter 4" later
tool pt_shell "5 and 6"       "Check site.sh" MISS
tool lc_shell "5 and 6"       "Check site.sh" MISS
for d in sky130_fd_sc_hd sky130_sram_macros sky130_fd_io sky130_fd_pr; do
  if [ -d "$PDK/libs.ref/$d" ]; then line ok "$d" "PDK library"; else line MISS "$d" "run scripts/setup/get_pdk.sh"; fi
done
if [ -n "$DISPLAY" ] && timeout 5 xset q > /dev/null 2>&1; then line ok display "windows can open"; else line MISS display "no screen for windows. Use VNC or ssh -X"; fi
free=$(df -Pk "$TUT_ROOT" | awk 'NR==2 { printf "%d", $4 / 1048576 }')
if [ "$free" -ge 5 ]; then line ok disk "$free GB free"; else line MISS disk "only $free GB free, 5 GB needed"; fi
if [ "$1" = licence ]; then
  T=$(mktemp -d); cd "$T" || exit 1
  start() { local n=$1; shift; if timeout 100 "$@" > "$n.log" 2>&1 < /dev/null; then line ok "$n" "started, licence found"; else line MISS "$n" "did not start:"; grep -m3 -i "licen\|error" "$n.log"; false; fi; }
  start vsim vsim -c -do "quit -f" & a=$!; start genus genus -batch -execute exit & b=$!
  start innovus innovus -nowin -batch -execute exit & c=$!; start pt_shell pt_shell -x exit & d=$!
  for p in $a $b $c $d; do wait $p || bad=1; done
  cd /; rm -rf "$T"
fi
[ $bad = 0 ] && echo "Everything is ready." || echo "Fix the lines marked MISS."
exit $bad
