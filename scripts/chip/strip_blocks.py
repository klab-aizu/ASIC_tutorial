# KLayout script: empty the RAM and the I/O cells in a copy of the GDS. They are finished blocks,
# drawn with rules of their own.
import os
import pya

ly = pya.Layout()
ly.read(os.environ["GDS"])
top = ly.top_cell()
blocks = [c for c in (ly.cell(i) for i in top.called_cells())
          if c.name == os.environ["RAM_NAME"] or c.name.startswith("sky130_ef_io__")]
names = sorted(c.name for c in blocks)
for name in names:
    c = ly.cell(name)
    if c is not None:
        c.prune_subcells()
        c.clear()
ly.write("noblocks.gds")
print("STRIPPED", len(names), names)
