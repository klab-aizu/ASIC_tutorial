source $env(TUT_ROOT)/scripts/verify/load.tcl
select top cell
expand
box grow c 1um      ;# some errors are marked just outside of the cell
drc style drc(full)
drc euclidean on
drc check
drc catchup
set f [open drc.rpt w]; set total 0
foreach {rule boxes} [drc listall why] { puts $f "[llength $boxes]\t$rule\t[lrange $boxes 0 999]"; incr total [llength $boxes] }
puts $f "TOTAL $total"; close $f
puts "DRC_TOTAL $total"
quit -noprompt
