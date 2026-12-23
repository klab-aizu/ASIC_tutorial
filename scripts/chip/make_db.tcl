# Library Compiler: convert the pad libraries to the .db format that PrimeTime reads
foreach {corner lib} {ss_100C_1v60 ss_ss_100C_1v60_3v00 ff_n40C_1v95 ff_ff_n40C_1v95_5v50} {
  set before [get_object_name [get_libs -quiet *]]
  read_lib $env(IO)/lib/sky130_ef_io__gpiov2_pad_wrapped_$lib.lib
  foreach l [get_object_name [get_libs *]] {
    if {[lsearch $before $l] < 0 && [string match *gpiov2* $l]} { write_lib $l -format db -output pad_$corner.db }
  }
}
puts "LC_DONE"
exit
