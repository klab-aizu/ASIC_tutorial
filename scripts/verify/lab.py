# KLayout script: plants errors in a copy of the finished layout. Used by scripts/lab.sh.
# Try to find the errors yourself before you read on.
import os
import random
import re
import pya

ly = pya.Layout()
ly.read(os.environ["GDS"])
top = ly.cell(os.environ["TOP"])
lab = os.environ["LAB"]
L = {n: ly.layer(*g) for n, g in dict(li1=(67, 20), met1=(68, 20), via=(68, 44), met2=(69, 20), via2=(69, 44), met3=(70, 20),
                                      via3=(70, 44), met4=(71, 20), nwell=(64, 20)).items()}
random.seed(sum(map(ord, lab)))
rams = [i.dbbox() for i in top.each_inst() if "sram" in i.cell.name]
area = top.dbbox().enlarged(-30, -30)


def touches(layer, box):
    return not pya.Region(top.begin_shapes_rec_touching(L[layer], box.to_itype(ly.dbu))).is_empty()


def place(w, h, layers):
    """a place of the size w x h where these layers are empty"""
    for _ in range(20000):
        x = round(random.uniform(area.left, area.right - w), 1)
        y = round(random.uniform(area.bottom, area.top - h), 1)
        box = pya.DBox(x, y, x + w, y + h)
        if any(r.enlarged(5, 5).touches(box) for r in rams):
            continue
        if not any(touches(l, box.enlarged(1, 1)) for l in layers):
            return x, y
    raise SystemExit("no free place found")


def draw(layer, x1, y1, x2, y2):
    top.shapes(L[layer]).insert(pya.DBox(x1, y1, x2, y2))


def say(text):
    open(os.environ["ANSWER"], "a").write(text + "\n")


def drop_filler(kind):
    fills = [i for i in top.each_inst() if i.cell.name == "sky130_fd_sc_hd__" + kind and not any(r.enlarged(15, 15).touches(i.dbbox()) for r in rams)]
    i = random.choice(sorted(fills, key=lambda i: (i.dbbox().left, i.dbbox().bottom)))
    b = i.dbbox()
    i.delete()
    say("a %s is missing at (%.2f, %.2f)" % (kind, b.center().x, b.center().y))


def signal_wires(layer):
    """long straight wires of the top cell on one layer, without the wide supply wires"""
    out = []
    for s in top.shapes(L[layer]).each():
        b = s.dbbox()
        if min(b.width(), b.height()) < 0.5 and max(b.width(), b.height()) > 12 and not any(r.touches(b) for r in rams):
            out.append(b)
    return sorted(out, key=lambda b: (b.left, b.bottom, b.right))


if lab == "drc1":
    x, y = place(6, 6, ["met2"]); draw("met2", x, y, x + 0.1, y + 4); say("met2 too narrow at (%.1f, %.1f)" % (x, y))
    x, y = place(6, 3, ["met3"]); draw("met3", x, y, x + 5, y + 0.4); draw("met3", x, y + 0.6, x + 5, y + 1); say("two met3 wires too close at (%.1f, %.1f)" % (x, y))
    x, y = place(3, 3, ["met2", "via2", "met3"]); draw("met2", x, y, x + 0.4, y + 0.4); draw("met3", x, y, x + 1, y + 1); draw("via2", x + 0.1, y + 0.03, x + 0.3, y + 0.23); say("via2 too close to the edge of met2 at (%.1f, %.1f)" % (x, y))
    x, y = place(3, 3, ["met1"]); draw("met1", x, y, x + 0.14, y + 0.3); say("met1 shape too small at (%.1f, %.1f)" % (x, y))
    drop_filler("fill_2")
elif lab == "drc2":
    b = random.choice(signal_wires("met2")); m = b.center()
    if b.width() < b.height():
        draw("met2", b.right + 0.08, m.y, b.right + 0.22, m.y + 3)
    else:
        draw("met2", m.x, b.top + 0.08, m.x + 3, b.top + 0.22)
    say("a new met2 wire next to a signal at (%.2f, %.2f)" % (m.x, m.y))
    x, y = place(4, 4, ["met3", "via3", "met4"]); draw("met3", x, y, x + 1, y + 1); draw("met4", x, y, x + 1, y + 1); draw("via3", x + 0.3, y + 0.3, x + 0.45, y + 0.5); say("via3 with the wrong size at (%.1f, %.1f)" % (x, y))
    drop_filler("tapvpwrvgnd_1")
elif lab == "lvs1":
    b = random.choice(signal_wires("met2")); m = b.center()
    cut = pya.Region((pya.DBox(b.left - 0.05, m.y - 0.2, b.right + 0.05, m.y + 0.2) if b.width() < b.height() else pya.DBox(m.x - 0.2, b.bottom - 0.05, m.x + 0.2, b.top + 0.05)).to_itype(ly.dbu))
    met2 = pya.Region(top.shapes(L["met2"])); top.shapes(L["met2"]).clear(); top.shapes(L["met2"]).insert(met2 - cut)
    say("met2 wire cut at (%.2f, %.2f)" % (m.x, m.y))
elif lab == "lvs2":
    # two neighbouring vertical met2 wires, joined by a legal piece of met2
    w = [b for b in signal_wires("met2") if b.width() < b.height()]
    pairs = []
    for i, a in enumerate(w):
        for c in w[i + 1:]:
            lo, hi = max(a.bottom, c.bottom), min(a.top, c.top)
            if 0.3 <= c.left - a.right < 1.5 and hi - lo > 6:
                box = pya.DBox(a.right, (lo + hi) / 2, c.left, (lo + hi) / 2 + 0.3)
                if not touches("met2", box.enlarged(-0.05, 0.3)):
                    pairs.append(box)
    b = random.choice(pairs); draw("met2", b.left - 0.05, b.bottom, b.right + 0.05, b.top); say("two met2 wires joined at (%.2f, %.2f)" % (b.center().x, b.center().y))
elif lab in ("lvs3", "lvs4", "lvs5"):
    # the layout stays as it is, the netlist changes
    f = os.environ["NETLIST"]; s = open(f).read()
    if lab == "lvs3":
        n = [m for m in re.finditer(r"sky130_fd_sc_hd__nand2_1 (\S+) ", s)]
        m = random.choice(n); s = s[:m.start()] + s[m.start():].replace("nand2_1", "nor2_1", 1); say("the netlist has a nor2_1 instead of a nand2_1 at %s" % m.group(1))
    elif lab == "lvs4":
        i = s.index("u_ram_x ("); a = re.compile(r"\.addr0\(\{(.*?)\}\)", re.S).search(s, i)
        n = [t.strip() for t in a.group(1).split(",")]; n[2], n[5] = n[5], n[2]
        s = s[:a.start(1)] + ", ".join(n) + s[a.end(1):]; say("address bits 5 and 2 of u_ram_x are exchanged in the netlist")
    else:
        m = random.choice(list(re.finditer(r"sky130_fd_sc_hd__buf_\d+ (\S+) \([^;]*;\n?|sky130_fd_sc_hd__clkbuf_\d+ (\S+) \([^;]*;\n?", s)))
        text = m.group(0); inp = re.search(r"\.A\(([^)]*)\)", text).group(1).strip(); out = re.search(r"\.X\(([^)]*)\)", text).group(1).strip()
        s = s[:m.start()] + s[m.end():]; say("the buffer %s (%s to %s) is missing in the netlist" % (m.group(1) or m.group(2), inp, out))
    open(f, "w").write(s)
ly.write(os.environ["OUT"])
print("LAB_DONE")
