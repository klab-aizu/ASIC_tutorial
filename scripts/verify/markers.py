# KLayout script: turn the DRC report from Magic into a file for the marker browser.
import os
import re
import pya

db = pya.ReportDatabase("DRC")
cell = db.create_cell(os.environ["TOP"])
for line in open("drc.rpt"):
    if "\t" not in line:
        continue
    _, rule, boxes = line.rstrip("\n").split("\t", 2)
    cat = db.create_category(rule)
    for b in re.findall(r"(-?\d+) (-?\d+) (-?\d+) (-?\d+)", boxes):
        db.create_item(cell, cat).add_value(pya.DBox(*[int(v) * 0.005 for v in b]))   # 1 unit in Magic is 5 nm
db.save("drc.lyrdb")
print("MARKERS_DONE")
