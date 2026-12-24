# KLayout script: remove the contents of the RAMs from the GDS. Only the ends of the wires at the edge stay,
# because our own wires are connected to them.
import os
import pya

ly = pya.Layout()
ly.read(os.environ["GDS"])
ram = ly.cell(os.environ["RAM_NAME"])
if ram:
    um = lambda v: int(round(v / ly.dbu))
    box = pya.Box(0, 0, um(479.78), um(397.5))
    frame = pya.Region(box) - pya.Region(box.enlarged(-um(2), -um(2)))
    edge = pya.Region(box) - pya.Region(box.enlarged(-um(0.4), -um(0.4)))
    keep = {}
    for metal in ((70, 20), (71, 20)):                        # met3 and met4, the layers of the pins
        l = ly.layer(*metal)
        keep[l] = (pya.Region(ram.begin_shapes_rec(l)).merged() & frame).interacting(edge)
    ram.prune_subcells()
    ram.clear()
    for l, r in keep.items():
        ram.shapes(l).insert(r)
ly.write("noram.gds")
print("STRIPPED")
