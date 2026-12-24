# Print the important part of a Netgen report: show_lvs.py REPORT [NUMBER OF BLOCKS]
import re
import sys

text = open(sys.argv[1], errors="replace").read()
limit = int(sys.argv[2]) if len(sys.argv) > 2 else 6
part = text[text.rfind("\nSubcircuit summary"):]
short = lambda c: c.replace("sky130_fd_sc_hd__", "").replace("sky130_sram_1kbyte_1rw1r_32x256_8", "RAM").rstrip()
# the two columns are separated by a bar at a fixed place
rows = [[short(l[:43]), short(l[44:])] for l in part.split("Subcircuit pins:")[0].split("\n") if l[43:44] == "|" and not l.startswith("---")]
block, blocks = None, []
print("%-44s %s" % ("LAYOUT", "NETLIST"))
for a, b in rows:
    if re.match(r"Number of", a) or "**Mismatch**" in a + b or "(no matching element)" in a + b:
        print("%-44s %s" % (a, b))
    if re.match(r"Net:|Instance:|\(no matching", a) or re.match(r"Net:|Instance:|\(no matching", b):
        block = []
        blocks.append(block)
    if block is not None and (a.strip() or b.strip()):
        block.append((a, b))
    if not a.strip() and not b.strip():
        block = None
supply = re.compile(r"Net: (VGND|VPWR) *$")
signal = [b for b in blocks if not (supply.match(b[0][0]) or supply.match(b[0][1]))]
nets = [b for b in signal if "Instance" not in b[0][0] + b[0][1]]
devices = [b for b in signal if b not in nets]
for name, group in (("Nets", nets), ("Devices", devices)):
    if group:
        print("\n%s without a partner: %d" % (name, len(group)))
        for b in group[:limit]:
            for x, y in b[:8]:
                print("  %-42s %s" % (x[:42], y[:60]))
            if len(b) > 8:
                print("  and %d more lines" % (len(b) - 8))
        if len(group) > limit:
            print("  and %d more" % (len(group) - limit))
print("\n" + ("Circuits match uniquely." if "Circuits match uniquely" in part else "Netlists do not match." if "do not match" in part else part.strip().split("\n")[-1]))
