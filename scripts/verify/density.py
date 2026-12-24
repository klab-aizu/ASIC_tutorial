# KLayout script: how much of each layer is covered with metal? Called by scripts/density.sh
import os
import pya

ly = pya.Layout(); ly.read(os.environ["GDS"]); top = ly.cell(os.environ["TOP"])
box = top.dbbox(); T = 100.0
rules = dict(li1=(67, 56, .35, .60), met1=(68, 36, .35, .60), met2=(69, 41, .35, .60), met3=(70, 34, .35, .60), met4=(71, 51, .35, .60), met5=(72, 59, .45, .76))
print("block %.0f x %.0f um" % (box.width(), box.height()))
print("%-5s %7s %9s %9s   %s" % ("layer", "all %", "lowest %", "highest %", "rule (whole block)"))
for name, (n, f, lo, hi) in rules.items():
    r = pya.Region(top.begin_shapes_rec(ly.layer(n, 20)))
    r += pya.Region(top.begin_shapes_rec(ly.layer(f, 28)))
    r.merge()
    total = r.area() * ly.dbu ** 2 / (box.width() * box.height())
    tiles = []
    nx, ny = max(1, int(box.width() // T)), max(1, int(box.height() // T))
    for i in range(nx):
        for j in range(ny):
            t = pya.DBox(box.left + i * T, box.bottom + j * T, box.left + (i + 1) * T, box.bottom + (j + 1) * T)
            c = pya.Region(top.begin_shapes_rec_touching(ly.layer(n, 20), t.to_itype(ly.dbu)))
            c += pya.Region(top.begin_shapes_rec_touching(ly.layer(f, 28), t.to_itype(ly.dbu)))
            tiles.append((c & pya.Region(t.to_itype(ly.dbu))).area() * ly.dbu ** 2 / T / T)
    print("%-5s %7.1f %9.1f %9.1f   %.0f to %.0f: %s" % (name, 100 * total, 100 * min(tiles), 100 * max(tiles), 100 * lo, 100 * hi, "ok" if lo <= total <= hi else "too little" if total < lo else "too much"))
