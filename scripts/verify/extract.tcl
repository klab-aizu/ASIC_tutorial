source $env(TUT_ROOT)/scripts/verify/load.tcl
extract path .
extract no all
extract all
ext2spice lvs
ext2spice -o layout.spice
puts "EXTRACT_DONE"
quit -noprompt
