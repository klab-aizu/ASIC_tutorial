# Called by scripts/hand_off.sh compare: the slack of some paths, with reader.sdc and with another file
set link_path "* $env(CELLS)/sky130_fd_sc_hd__ss_100C_1v60.db"
read_verilog reader.v; current_design reader; link_design
proc slack {type args} {
  set p [eval get_timing_paths -delay_type $type $args]
  if {[sizeof_collection $p] == 0} { return "none" }
  set s [get_attribute $p slack]
  if {![string is double -strict $s]} { return "none" }
  return [format %.2f $s]
}
proc measure {file} {
  reset_design; read_sdc $file; update_timing
  set out {}
  foreach type {max min} word {setup hold} {
    foreach p {in_valid pixel[*]} { lappend out "$word, from $p" [slack $type -from [get_ports $p]] }
    foreach p {in_ready out_valid result[*]} { lappend out "$word, to $p" [slack $type -to [get_ports $p]] }
    lappend out "$word, between flip-flops" [slack $type -from [get_clocks clk] -to [all_registers -data_pins]]
  }
  return $out
}
set good [measure $env(HO_GOOD)]; set mine [measure $env(HO_SDC)]
set f [open compare.new w]; set bad 0
puts $f [format "%-28s %12s %12s" "slack in ns" "your file" "right"]
foreach {name a} $good {x b} $mine {
  if {$a eq $b} { set note "" } else { set note "   <- different"; incr bad }
  puts $f [format "%-28s %12s %12s%s" $name $b $a $note]
}
if {$bad} { puts $f "RESULT: FAIL, $bad lines are different" } else { puts $f "RESULT: PASS" }
close $f; file rename -force compare.new compare.txt
exit
