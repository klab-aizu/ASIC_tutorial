# KLayout script: remove the RAM block's contents from the GDS and keep an empty cell in its place.
import os
import pya

ly = pya.Layout()
ly.read(os.environ["GDS"])
ram = ly.cell(os.environ["RAM_NAME"])
ram.prune_subcells()
ram.clear()
ly.write("noram.gds")
print("STRIPPED", [c.name for c in ly.top_cells()], ly.cells(), "cells")
