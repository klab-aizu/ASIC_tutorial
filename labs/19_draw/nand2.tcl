# Solution of the exercise: a NAND gate with two inputs. layer x1 y1 x2 y2, in um.
proc rect {layer x1 y1 x2 y2} { box ${x1}um ${y1}um ${x2}um ${y2}um; paint $layer }
proc pin {name layer x1 y1 x2 y2 number} { box ${x1}um ${y1}um ${x2}um ${y2}um; label $name c $layer; port make $number }

# 1. two NMOS in series: VGND, gate A, gate B, Y
rect ndiff 0.35 1.00 2.04 1.65
rect poly  0.80 0.85 0.95 3.95
rect poly  1.44 0.85 1.59 3.95
# 2. two PMOS side by side: VPWR, gate A, Y, gate B, VPWR
rect nwell 0.00 2.55 2.39 4.75
rect pdiff 0.35 2.80 2.04 3.80
# 3. contacts
rect ndiffc 0.47 1.20 0.64 1.45
rect ndiffc 1.75 1.20 1.92 1.45
rect pdiffc 0.47 3.05 0.64 3.55
rect pdiffc 1.11 3.05 1.28 3.55
rect pdiffc 1.75 3.05 1.92 3.55
rect poly   0.42 2.05 0.95 2.35
rect polycont 0.50 2.115 0.67 2.285
rect poly   1.44 2.05 1.97 2.35
rect polycont 1.72 2.115 1.89 2.285
# 4. taps
rect psubdiff  0.35 0.10 2.04 0.50
rect psubdiffcont 0.47 0.215 1.92 0.385
rect nsubdiff  0.35 4.15 2.04 4.55
rect nsubdiffcont 0.47 4.265 1.92 4.435
# 5. wires on li1
rect li 0.35 0.215 2.04 0.385
rect li 0.47 0.215 0.64 1.53
rect li 0.35 4.265 2.04 4.435
rect li 0.47 2.97 0.64 4.435
rect li 1.75 2.97 1.92 4.435
rect li 1.11 1.75 1.28 3.63
rect li 1.11 1.75 1.92 1.92
rect li 1.75 1.12 1.92 1.92
rect li 0.42 2.115 0.75 2.285
rect li 1.64 2.115 1.97 2.285
# 6. names of the pins
pin VGND li 0.80 0.24 0.95 0.36 1
pin VPWR li 0.80 4.29 0.95 4.41 2
pin A    li 0.52 2.14 0.64 2.26 3
pin B    li 1.74 2.14 1.86 2.26 4
pin Y    li 1.13 2.54 1.26 2.66 5
