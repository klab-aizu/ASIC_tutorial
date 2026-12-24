# Solution: the six drawings without errors. layer x1 y1 x2 y2, in um.
proc rect {layer x1 y1 x2 y2} { box ${x1}um ${y1}um ${x2}um ${y2}um; paint $layer }
# 1. width: 0.14
rect met1 0.0 0.0 0.14 2.0
# 2. space: 0.14
rect met1 3.0 0.0 3.20 2.0
rect met1 3.34 0.0 3.54 2.0
# 3. enclosure: 0.03 on two sides, 0.06 or more on the other two
rect li 5.9 0.4 6.3 1.0
rect viali 6.0 0.6 6.17 0.77
rect met1 5.97 0.54 6.20 1.2
# 4. area: 0.20 x 0.42 = 0.084
rect met1 8.0 0.0 8.20 0.42
# 5. extension: 0.13 on both sides
rect ndiff 10.0 0.0 11.0 0.6
rect poly 10.4 -0.13 10.55 0.75
# 6. space between two different layers: 0.075
rect ndiff 13.0 0.0 13.6 0.6
rect poly 13.675 0.0 13.855 1.0
# a tap to the substrate, less than 15 um from both transistors
rect psubdiff 11.8 0.0 12.3 0.6
rect psubdiffcont 11.965 0.215 12.135 0.385
rect li 11.965 0.1 12.135 0.5
