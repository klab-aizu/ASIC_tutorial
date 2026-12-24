# Sourced by timing.sh and power.sh: the cell library in the format of PrimeTime, made once by Library Compiler
for t in genus pt_shell lc_shell; do command -v $t > /dev/null || { echo "$t not found. This script needs Genus and PrimeTime with Library Compiler."; exit 2; }; done
LIB=sky130_fd_sc_hd__ss_100C_1v60; CELLS=$TUT_ROOT/work/cells; export PT_DB=$CELLS/$LIB.db; mkdir -p "$CELLS"
[ -f "$PT_DB" ] || ( cd "$CELLS" || exit 1; echo "Preparing the cell library for PrimeTime (only the first time)"
  printf 'read_lib %s\nwrite_lib %s -format db -output new.db\nexit\n' "$SC/lib/$LIB.lib" $LIB > lc.tcl
  lc_shell -f lc.tcl > lc.out 2>&1 < /dev/null; mv new.db $LIB.db ) || { echo "lc_shell failed, see work/cells/lc.out"; exit 1; }
