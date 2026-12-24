# Writes the power grid of one net and the power of every cell into two text files, for ir_drop.py
set_interactive_constraint_modes {}
report_power -view setup_slow -instances * -outfile ir/instances.rpt > /dev/null
foreach netname {VPWR VGND} {
  set f [open ir/$netname.txt w]
  set n [dbGet top.nets.name $netname -p]
  foreach w [dbGet $n.sWires] { puts $f "wire [dbGet $w.layer.name] [join [dbGet $w.box]]" }
  foreach v [dbGet $n.sVias] {
    puts $f "via [dbGet $v.via.botLayer.name] [dbGet $v.via.topLayer.name] [join [dbGet $v.pt]] [llength [dbGet $v.cutRects]]"
  }
  foreach b [dbGet [dbGet top.pgTerms.name $netname -p].pins.allShapes.shapes.rect] { puts $f "pin met5 [join $b]" }
  close $f
}
set f [open ir/cells.txt w]
foreach i [dbGet top.insts] { puts $f "[dbGet $i.name] [dbGet $i.cell.name] [join [dbGet $i.box]]" }
close $f
puts "DUMP_DONE"
exit
