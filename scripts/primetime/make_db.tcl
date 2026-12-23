# Library Compiler: convert the .lib files to the .db format that PrimeTime reads
foreach c {ss_100C_1v60 ff_n40C_1v95 tt_025C_1v80} {
  read_lib $env(SC)/lib/sky130_fd_sc_hd__$c.lib
  write_lib sky130_fd_sc_hd__$c -format db -output sc_$c.db
}
read_lib $env(RAM_LIB)
write_lib $env(RAM_NAME)_TT_1p8V_25C_lib -format db -output ram_TT.db
puts "LC_DONE"
exit
