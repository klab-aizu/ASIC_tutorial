source $env(TUT_ROOT)/scripts/chip/load.tcl
select top cell
expand
drc style drc(full)
drc euclidean on
drc check
drc catchup
set f [open drc.rpt w]; set total 0
foreach {rule boxes} [drc listall why] { puts $f "[llength $boxes]\t$rule\t$boxes"; incr total [llength $boxes] }
puts $f "TOTAL $total"; close $f
puts "DRC_TOTAL $total"
quit -noprompt
