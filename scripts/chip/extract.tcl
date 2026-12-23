source $env(TUT_ROOT)/scripts/chip/load.tcl
extract path .
extract no all
extract all
ext2spice lvs
ext2spice -o uart_sram_chip.spice
puts "EXTRACT_DONE"
quit -noprompt
