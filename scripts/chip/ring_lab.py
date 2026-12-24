# KLayout script: take cells out of the pad ring in a copy of the finished chip. See ring_lab.sh
import os
import pya

ly = pya.Layout()
ly.read(os.environ["GDS"])
top = ly.top_cell()
um = 1 / ly.dbu
for spot in os.environ["SPOTS"].split():          # x,y inside a spacer cell
    x, y = [float(v) * um for v in spot.split(",")]
    n = 0
    for inst in list(top.each_inst()):
        if inst.cell.name.startswith("sky130_ef_io__com_bus_slice") and inst.bbox().contains(pya.Point(x, y)):
            print("removed", inst.cell.name, "at", inst.dbbox())
            inst.delete()
            n += 1
    if n != 1:
        print("expected one spacer at", spot, "found", n)
        os._exit(1)
ly.write(os.environ["OUTGDS"])
