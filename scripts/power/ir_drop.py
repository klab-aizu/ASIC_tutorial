"""Voltage drop in the power grid: every wire becomes a chain of resistors, every cell takes its current out.
   ir_drop.py FOLDER NET [volt] [feed=pin|ring]      called by scripts/ir_drop.sh
The unknown voltages follow from the rule that all currents at a point add up to zero."""
import sys, re, collections
d, net = sys.argv[1], sys.argv[2]
VDD = float(sys.argv[3]) if len(sys.argv) > 3 else 1.6
feed = [a[5:] for a in sys.argv if a.startswith("feed=")] or ["pin"]
SHEET = dict(met1=0.125, met2=0.125, met3=0.047, met4=0.047, met5=0.0285)      # ohm per square
CUT = dict(met1=4.5, met2=3.41, met3=3.41, met4=0.38)                          # ohm for one cut, up to the next layer

wires, vias, pins = [], [], []
for l in open(d + "/%s.txt" % net):
    p = l.split()
    if p[0] == "wire":
        x1, y1, x2, y2 = map(float, p[2:6])
        if p[1] in SHEET: wires.append((p[1], x1, y1, x2, y2))
    elif p[0] == "via": vias.append((p[1], p[2], float(p[3]), float(p[4]), max(1, int(p[5]))))
    elif p[0] == "pin": pins.append(tuple(map(float, p[2:6])))

power, name = {}, None
for l in open(d + "/instances.rpt"):
    p = l.split()
    if len(p) == 1: name = p[0]; continue              # a long name stands on a line of its own
    if name and len(p) == 8: p.insert(0, name)
    name = None
    if len(p) >= 6 and p[-1].startswith("sky130"):
        try: power[p[0]] = float(p[-3]) / 1000         # the column "total", mW -> W
        except ValueError: pass
cells = []
for l in open(d + "/cells.txt"):
    p = l.split(); cells.append((p[0].strip("{}"), p[1]) + tuple(map(float, p[2:6])))

# find the wires at a point quickly
grid = collections.defaultdict(list); G = 20.0
for i, (la, x1, y1, x2, y2) in enumerate(wires):
    for gx in range(int(x1 // G), int(x2 // G) + 1):
        for gy in range(int(y1 // G), int(y2 // G) + 1): grid[la, gx, gy].append(i)
def at(la, x, y, e=0.01):
    return [i for i in grid[la, int(x // G), int(y // G)] if wires[i][1] - e <= x <= wires[i][3] + e and wires[i][2] - e <= y <= wires[i][4] + e]

rams = [c for c in cells if "sram" in c[1]]
points = collections.defaultdict(dict)                 # wire -> {position along the wire: node}
parent = {}
def find(a):
    while parent[a] != a: parent[a] = parent[parent[a]]; a = parent[a]
    return a
def new(where):
    parent[where] = where; return where
def tap(i, x, y):
    la, x1, y1, x2, y2 = wires[i]
    pos = round(x if x2 - x1 >= y2 - y1 else y, 2)
    if pos not in points[i]: points[i][pos] = new((la, i, pos))
    return points[i][pos]
def join(nodes):
    for n in nodes[1:]: parent[find(n)] = find(nodes[0])
def ram_node(x, y):
    for c in rams:
        if c[2] <= x <= c[4] and c[3] <= y <= c[5]:
            n = ("ram", c[0]); parent.setdefault(n, n); return n

R = []                                                 # (node, node, ohm)
for bot, top, x, y, n in vias:
    ends = []
    for la in (bot, top):
        w = at(la, x, y)
        if w: t = [tap(i, x, y) for i in w]; join(t); ends.append(t[0])
        else:
            r = ram_node(x, y) if la in ("met3", "met4") else None
            if not r:                                  # two vias on top of each other, without a wire between them
                r = ("stack", la, round(x, 2), round(y, 2)); parent.setdefault(r, r)
            ends.append(r)
    if len(ends) == 2: R.append((ends[0], ends[1], CUT.get(bot, 9.3) / n))
# wires of the same layer that touch
for i, (la, x1, y1, x2, y2) in enumerate(wires):
    for x, y in ((x1, (y1 + y2) / 2), (x2, (y1 + y2) / 2), ((x1 + x2) / 2, y1), ((x1 + x2) / 2, y2)):
        for j in at(la, x, y):
            if j != i: join([tap(i, x, y), tap(j, x, y)])

# currents
current = collections.defaultdict(float); lost = 0.0
rails = sorted((w[2] + w[4]) / 2 for w in wires if w[0] == "met1" and w[3] - w[1] > w[4] - w[2])
for name, cell, x1, y1, x2, y2 in cells:
    i = power.get(name, 0.0) / VDD
    if not i: continue
    if "sram" in cell: n = ("ram", name); parent.setdefault(n, n); current[n] += i; continue
    w = at("met1", (x1 + x2) / 2, y1) or at("met1", (x1 + x2) / 2, y2)
    if w: current[tap(w[0], (x1 + x2) / 2, 0)] += i
    else: lost += i

# where the current comes in
fixed = set()
ring = [i for i, w in enumerate(wires) if w[0] in ("met4", "met5") and abs(min(w[3] - w[1], w[4] - w[2]) - 3) < 0.01]
src = []
if feed[0] == "ring": src = ring
else:
    for p in pins: src += [i for i in at("met5", (p[0] + p[2]) / 2, (p[1] + p[3]) / 2)]
for i in src:
    if not points[i]: tap(i, wires[i][1], wires[i][2])

for i, ps in points.items():
    la, x1, y1, x2, y2 = wires[i]; width = min(x2 - x1, y2 - y1); s = sorted(ps)
    for a, b in zip(s, s[1:]): R.append((ps[a], ps[b], max(SHEET[la] * (b - a) / width, 1e-6)))
fixed = {find(n) for i in src for n in points[i].values()}

# solve with conjugate gradients
g = collections.defaultdict(lambda: collections.defaultdict(float))
for a, b, r in R:
    a, b = find(a), find(b)
    if a != b: g[a][b] += 1 / r; g[b][a] += 1 / r
reach, todo = set(fixed), list(fixed)
while todo:
    for b in g[todo.pop()]:
        if b not in reach: reach.add(b); todo.append(b)
I = collections.defaultdict(float)
for n, i in current.items():
    n = find(n)
    if n in reach: I[n] += i
    else: lost += i
nodes = [n for n in reach if n not in fixed]; num = {n: k for k, n in enumerate(nodes)}
diag = [sum(g[n].values()) for n in nodes]; adj = [[(num[m], c) for m, c in g[n].items() if m in num] for n in nodes]
b = [I[n] for n in nodes]; x = [0.0] * len(nodes); r = b[:]; z = [q / w for q, w in zip(r, diag)]; p = z[:]; rz = sum(q * w for q, w in zip(r, z)); first = rz
for step in range(5000):
    if rz <= first * 1e-14: break
    Ap = [dd * pk - sum(c * p[m] for m, c in ad) for dd, pk, ad in zip(diag, p, adj)]
    al = rz / sum(q * w for q, w in zip(p, Ap))
    x = [q + al * w for q, w in zip(x, p)]; r = [q - al * w for q, w in zip(r, Ap)]
    z = [q / w for q, w in zip(r, diag)]; new_rz = sum(q * w for q, w in zip(r, z)); be = new_rz / rz; rz = new_rz
    p = [q + be * w for q, w in zip(z, p)]
drop = dict(zip(nodes, x)); drop.update({n: 0.0 for n in fixed})

print("%s: %d resistors, %d points, total current %.2f mA" % (net, len(R), len(nodes), 1000 * sum(I.values())))
if lost: print("  not connected to the feed: %.3f mA" % (1000 * lost))
for la in ("met5", "met4", "met1"):
    v = [(drop.get(find(n), 0), wires[i], pos) for i, ps in points.items() if wires[i][0] == la for pos, n in ps.items() if find(n) in drop]
    if v:
        m, w, pos = max(v, key=lambda t: t[0]); hor = w[3] - w[1] >= w[4] - w[2]
        print("  worst on %s: %6.2f mV at (%.0f, %.0f)" % (la, 1000 * m, pos if hor else (w[1] + w[3]) / 2, (w[2] + w[4]) / 2 if hor else pos))
for c in rams: print("  %s: %6.2f mV" % (c[0], 1000 * drop.get(find(("ram", c[0])), float("nan")) if ("ram", c[0]) in parent else float("nan")))
with open(d + "/%s_drop.txt" % net, "w") as f:
    for i, ps in points.items():
        la, x1, y1, x2, y2 = wires[i]; hor = x2 - x1 >= y2 - y1
        for pos, n in ps.items():
            if find(n) in drop: f.write("%s %.2f %.2f %.3f\n" % (la, pos if hor else (x1 + x2) / 2, (y1 + y2) / 2 if hor else pos, 1000 * drop[find(n)]))
