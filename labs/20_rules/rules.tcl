# Six small drawings, one for each family of rules. Each one breaks its rule. layer x1 y1 x2 y2, in um.
proc rect {layer x1 y1 x2 y2} { box ${x1}um ${y1}um ${x2}um ${y2}um; paint $layer }
# 1. width
rect met1 0.0 0.0 0.10 2.0
# 2. space
rect met1 3.0 0.0 3.20 2.0
rect met1 3.3 0.0 3.50 2.0
# 3. enclosure: a contact from li1 to met1 (Magic calls it viali), with too little met1 around it
rect li 5.9 0.4 6.3 1.0
rect viali 6.0 0.6 6.17 0.77
rect met1 5.99 0.57 6.18 1.2
# 4. area
rect met1 8.0 0.0 8.20 0.2
# 5. extension: the gate has to reach beyond the diffusion
rect ndiff 10.0 0.0 11.0 0.6
rect poly 10.4 -0.05 10.55 0.75
# 6. space between two different layers
rect ndiff 13.0 0.0 13.6 0.6
rect poly 13.62 0.0 13.80 1.0
