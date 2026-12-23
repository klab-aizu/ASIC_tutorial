# Innovus cannot attach the analog buses AMUXBUS_A and AMUXBUS_B to spacer and corner cells, so they
# are missing in its netlist. They run through every I/O cell in the ring; add them for LVS.
import re
import sys

text = open(sys.argv[1]).read()
count = 0


def fix(match):
    global count
    count += 1
    head, pins = match.group(1), match.group(2)
    pins = re.sub(r"\s*\.AMUXBUS_[AB]\s*\([^)]*\)\s*,?", "", pins).rstrip().rstrip(",")
    return head + pins + ",\n\t.AMUXBUS_A(AMUXBUS_A),\n\t.AMUXBUS_B(AMUXBUS_B) );"


text = re.sub(r"(\bsky130_ef_io__\w+\s+\S+\s*\()(.*?\))\s*\);", fix, text, flags=re.S)
open(sys.argv[2], "w").write(text)
print("JOINED", count)
