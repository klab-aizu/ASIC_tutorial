# KLayout script: plant errors in a copy of the finished layout. Used by lab.sh.
# Try to find the errors yourself before you read on.
import os
import pya

ly = pya.Layout()
ly.read(os.environ["GDS"])
top = ly.cell("uart_sram")
lab = os.environ["LAB"]
L = {n: ly.layer(*g) for n, g in dict(met1=(68, 20), met2=(69, 20), met3=(70, 20), via2=(69, 44)).items()}


def free(layer, box):
    if not pya.Region(top.begin_shapes_rec_touching(L[layer], pya.DBox(*box).to_itype(ly.dbu))).is_empty():
        print("There is already %s at %s. Choose another place." % (layer, box), flush=True)
        os._exit(1)


def draw(layer, x1, y1, x2, y2, check=True):
    if check:
        free(layer, (x1 - 0.5, y1 - 0.5, x2 + 0.5, y2 + 0.5))
    return lambda: top.shapes(L[layer]).insert(pya.DBox(x1, y1, x2, y2))


if lab == "drc":
    shapes = [
        draw("met2", 45.0, 300.0, 45.1, 304.0),
        draw("met3", 43.0, 320.0, 47.0, 320.4), draw("met3", 43.0, 320.6, 47.0, 321.0),
        draw("met2", 45.0, 340.0, 45.2, 340.2), draw("met3", 44.8, 339.8, 45.4, 340.4), draw("via2", 45.0, 340.0, 45.2, 340.2),
        draw("met2", 45.0, 360.0, 45.14, 360.3),
    ]
    for s in shapes:
        s()
    gaps = [i for i in top.each_inst() if i.cell.name == "sky130_fd_sc_hd__fill_2" and i.dbbox().bottom > 400]
    min(gaps, key=lambda i: (i.dbbox().left, i.dbbox().bottom)).delete()
elif lab == "lvs1":
    cut = pya.Region(pya.DBox(256.6, 64.6, 257.2, 65.2).to_itype(ly.dbu))
    met2 = pya.Region(top.shapes(L["met2"]))
    top.shapes(L["met2"]).clear()
    top.shapes(L["met2"]).insert(met2 - cut)
elif lab == "lvs2":
    draw("met2", 215.51, 60.0, 215.97, 60.3, check=False)()
ly.write(os.environ["OUT"])
print("LAB_DONE")
