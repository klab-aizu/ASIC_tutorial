from draw import *
S = '06_io_pads/'
SIDES = {'l': (('rst_n', 268, 80), ('clk', 412, 80), ('', 556, 20), ('rxd', 640, 80)), 'r': (('VSSIO', 266, 75), ('txd', 407, 80), ('', 553, 20), ('VDDA', 639, 75)),
         'b': (('VCCD', 283, 75), ('', 441, 20), ('VSSD', 544, 75), ('VDDIO', 702, 75)), 't': (('VSSA', 287, 75), ('VCCD', 445, 75), ('', 603, 20), ('VSSD', 706, 75))}

def ring(s, X0, Y0, k, names=True, dim=None):
    X = lambda u: X0 + u * k; Y = lambda u: Y0 + (984 - u) * k
    def b(x, y, w, h, *a, **q): s.r(X(x), Y(y + h), w * k, h * k, *a, **q)
    b(0, 0, 1064, 984, 'n', rx=0, fill='#f1f5f9'); b(200, 200, 664, 584, 'n', rx=0, fill='#ffffff'); b(252, 252, 560, 480, 'b', 'core' if names else None, 17, rx=0)
    for x, y, w, h in ((0, 0, 200, 204), (860, 0, 204, 200), (864, 780, 200, 204), (0, 784, 204, 200)): b(x, y, w, h, 'y', 'corner' if names else None, 12, rx=0, b=False)
    for sd, cells in SIDES.items():
        for n, p, w in cells:
            sig = n in ('rst_n', 'clk', 'rxd', 'txd'); q = 'b' if sig else 'p' if not n else 'r' if n in ('VCCD', 'VDDIO', 'VDDA') else 'n'; d = 211 if sig else 198
            x, y, ww, hh = {'l': (0, p, d, w), 'r': (1064 - d, p, d, w), 'b': (p, 0, w, d), 't': (p, 984 - d, w, d)}[sd]
            b(x, y, ww, hh, q, n if (names and n) else None, 12.5 if sd in 'lr' else 10, rx=0)
    return X, Y

@fig(S + 'four_jobs', 900, 290)
def _(s):
    s.r(20, 100, 110, 80, 'y', 'Wire to the\npackage', 14); s.l([(130, 140), (176, 140)], INK, 4); s.r(180, 40, 520, 210, 'n', rx=10, fill='#f8fafc'); s.t(196, 64, 'I/O pad', 15, a='start', b=True)
    s.r(200, 104, 80, 72, 'o', 'bond\npad', 14); s.l([(280, 140), (320, 140)], INK, 2.4); s.l([(320, 90), (320, 200)], INK, 2.4); s.dot(320, 140)
    s.r(350, 70, 130, 44, 'b', 'strong output', 13.5); s.l([(350, 92), (324, 92)], BLUE, 2.4, True); s.r(350, 178, 130, 44, 'g', 'input buffer', 13.5); s.l([(320, 200), (346, 200)], GREEN, 2.4, True); s.r(350, 124, 130, 44, 'r', 'ESD diodes', 13.5); s.l([(320, 146), (346, 146)], RED, 2.4, True)
    s.r(530, 70, 150, 152, 'p', 'level shifters', 14, sub='3.3 V outside,\n1.8 V inside'); s.l([(530, 92), (484, 92)], BLUE, 2.4, True); s.l([(480, 200), (526, 200)], GREEN, 2.4, True)
    s.r(760, 70, 120, 152, 'b', 'core', 16, sub='1.8 V'); s.l([(760, 100), (684, 100)], BLUE, 2.4, True); s.t(724, 92, 'OUT', 12, mono=True); s.l([(680, 196), (756, 196)], GREEN, 2.4, True); s.t(720, 188, 'IN', 12, mono=True)
    for x, y, n in ((200, 104, 1), (350, 70, 2), (530, 70, 3), (350, 124, 4)): s.num(x, y, n)
    s.t(440, 278, '1 contact   2 drive   3 level   4 protection', 13.5, GREY)

@fig(S + 'ring_map', 900, 460)
def _(s):
    ring(s, 24, 16, .43)
    for i, (k, t, d) in enumerate((('b', 'signal pads', '80 um wide, 13 um deeper than the others'), ('r', 'supply pads', 'VCCD: 1.8 V. VDDIO and VDDA: 3.3 V'), ('n', 'ground pads', 'VSSD, VSSIO, VSSA'), ('p', 'connection cells', 'one on each side'), ('y', 'corners', 'only lead the rails around the bend'))): y = 60 + i * 54; s.r(520, y, 30, 30, k, rx=2); s.t(564, y + 12, t, 15, a='start', b=True); s.t(564, y + 31, d, 13, GREY, 'start')
    s.t(520, 356, 'The grey area between the cells is filled with\nspacers, so that the supply rails run around the\nwhole chip.', 13.5, a='start')

@fig(S + 'drive_modes', 900, 340)
def _(s):
    M = (('001', 'input only', 0, 0), ('010', 'pull-up', 'R', 1), ('110', 'strong', 1, 1), ('100', 'open drain', 0, 1))
    for i, (dm, n, up, dn) in enumerate(M):
        x = 14 + i * 222; X = x + 96; i and s.l([(x - 6, 16), (x - 6, 324)], LINE, 1); s.t(X, 34, 'DM = ' + dm, 15, b=True, mono=True); s.t(X, 56, n, 14, GREY); s.l([(X - 40, 78), (X + 40, 78)], RED, 3); s.t(X + 48, 83, '3.3 V', 12, RED, 'start'); s.l([(X - 40, 250), (X + 40, 250)], GREY, 3)
        if up == 1: s.l([(X, 78), (X, 90)]); s.r(X - 24, 90, 48, 40, 'b', 'on/off', 12, b=False); s.l([(X, 130), (X, 164)])
        elif up == 'R': s.l([(X, 78), (X, 88), (X - 8, 92), (X + 8, 100), (X - 8, 108), (X + 8, 116), (X - 8, 124), (X, 130), (X, 164)], ORANGE, 2.4); s.t(X + 16, 114, 'few kohm', 12.5, ORANGE, 'start')
        else: s.t(X, 118, 'off', 13, GREY)
        if dn: s.l([(X, 164), (X, 198)]); s.r(X - 24, 198, 48, 40, 'b', 'on/off', 12, b=False); s.l([(X, 238), (X, 250)])
        else: s.t(X, 222, 'off', 13, GREY)
        s.l([(X, 164), (X + 60, 164)]); s.r(X + 60, 148, 44, 32, 'o', 'pad', 13); s.dot(X, 164)
        s.t(X + 4, 284, ('only listens', 'OUT = 0: strong 0\nOUT = 1: weak 1', 'OUT = 0: strong 0\nOUT = 1: strong 1', 'OUT = 0: strong 0\nOUT = 1: nobody drives')[i], 13)

@fig(S + 'tie_loop', 900, 260)
def _(s):
    for x, t, c in ((30, 'Wrong', RED), (480, 'Right', GREEN)): s.t(x, 34, t, 16, c, 'start', True)
    s.l([(450, 16), (450, 244)], LINE, 1)
    s.r(40, 90, 120, 64, 'b', 'tie cell', sub='1.8 V'); s.l([(160, 122), (256, 122)], RED, 2.6, True); s.r(260, 60, 150, 140, 'n', rx=6); s.t(335, 180, '3.3 V circuit', 13, GREY); s.t(268, 127, 'ENABLE_H', 13, a='start', mono=True); s.t(230, 232, '1.8 V is not a clear 1 for a 3.3 V input', 13, RED)
    s.r(500, 60, 200, 140, 'n', rx=6); s.t(600, 180, '3.3 V circuit', 13, GREY); s.t(692, 92, 'TIE_HI_ESD', 13, a='end', mono=True); s.t(692, 142, 'ENABLE_H', 13, a='end', mono=True); s.l([(700, 88), (770, 88), (770, 138), (706, 138)], GREEN, 2.6, True); s.t(782, 108, 'net hi:\nalways 3.3 V', 13, GREEN, 'start'); s.t(660, 232, 'the pad makes the right level itself', 13, GREEN)

@fig(S + 'side_math', 900, 220)
def _(s):
    k = .82; X = lambda u: 12 + u * k; y = 70
    s.r(X(0), y, 200 * k, 70, 'y', 'corner', 14, rx=0); s.r(X(860), y, 204 * k, 70, 'y', 'corner', 14, rx=0)
    e = 200
    for n, p, w in SIDES['b']:
        s.r(X(e), y, (p - e) * k, 70, 'w', '?', 18, rx=0, dash='4 3'); s.r(X(p), y, w * k, 70, 'p' if not n else 'r' if n[1] != 'S' else 'n', n or '', 14, rx=0); s.t(X(p + w / 2.), y + 90, w, 13, GREY); e = p + w
    s.r(X(e), y, (860 - e) * k, 70, 'w', '?', 18, rx=0, dash='4 3'); s.dim(X(200), X(860), 48, '660 um', INK); s.t(X(200), y + 90, 'x = 200', 13, a='middle', b=True); s.t(X(860), y + 90, 'x = 860', 13, b=True); s.t(X(530), 200, 'The five gaps are all the same. How wide is one, and where does each cell start?', 14, GREY)

@fig(S + 'rotation', 900, 250)
def _(s):
    s.t(20, 30, 'In the library', 15, a='start', b=True)
    def pad(x, y, d, n):
        W, H = 60, 120
        if d in 'tb': s.r(x, y, W, H, 'b', rx=2); s.r(x + 8, y + (8 if d == 't' else H - 48), 44, 40, 'o', 'pad', 12, rx=2, b=False); s.r(x + 6, y + (H - 10 if d == 't' else 4), 48, 6, 'g', rx=0, lw=1)
        else: s.r(x, y, H, W, 'b', rx=2); s.r(x + (8 if d == 'l' else H - 48), y + 8, 40, 44, 'o', 'pad', 12, rx=2, b=False); s.r(x + (H - 10 if d == 'l' else 4), y + 6, 6, 48, 'g', rx=0, lw=1)
    pad(40, 54, 't', ''); s.t(114, 76, 'outside', 13, ORANGE, 'start'); s.t(114, 172, 'pins to the core', 13, GREEN, 'start')
    for i, (d, n, t) in enumerate((('t', 'R0', 'top'), ('l', 'R90', 'left'), ('b', 'R180', 'bottom'), ('r', 'R270', 'right'))):
        x = 290 + i * 152; pad(x + (30 if d in 'tb' else 0), 54 + (0 if d in 'tb' else 30), d, n); s.t(x + 60, 204, n, 16, b=True, mono=True); s.t(x + 60, 226, t + ' side', 13, GREY)
    s.l([(250, 20), (250, 230)], LINE, 1)

@fig(S + 'align', 900, 310)
def _(s):
    for i, (t, c) in enumerate((('Right: outer edges in line', GREEN), ('Wrong: inner edges in line', RED))):
        x = 30 + i * 440; s.t(x + 180, 30, t, 15, c, b=True); y0 = 50; off = 0 if i == 0 else 26
        s.r(x, y0 + (0 if i == 0 else 0), 150, 210, 'b', rx=0, fill='#eff6ff'); s.r(x + 160, y0 + (26 if i == 0 else 0), 200, 184, 'n', rx=0, fill='#ffffff')
        for j, (n, q) in enumerate((('VCCD', 'r'), ('VDDIO', 'o'), ('VSSIO', 'n'), ('VSSA', 'g'))):
            yy = y0 + 40 + j * 28; s.r(x, yy, 150, 18, q, n, 11.5, rx=0, b=False); s.r(x + 160, yy - off, 200, 18, q, n, 11.5, rx=0, b=False)
            if i == 0: s.r(x + 149, yy, 12, 18, q, rx=0, lw=0)
        s.t(x + 75, 250, 'signal pad', 13); s.t(x + 260, 228, 'supply pad or spacer', 13)
    s.l([(20, 260), (400, 260)], GREEN, 2, dash='6 4'); s.t(200, 286, 'edge of the chip', 13, GREY); s.l([(460, 50), (840, 50)], RED, 2, dash='6 4'); s.t(650, 286, 'the rails do not meet, or meet the wrong one', 13, RED); s.vdim(398, 52, 74, '', INK); s.t(406, 68, '13 um', 12.5, a='start')
    s.l([(442, 16), (442, 294)], LINE, 1)

@fig(S + 'ring_break', 900, 420)
def _(s):
    for i, t in enumerate(('One gap: every rail is still one net', 'Two gaps: every rail is in two pieces')):
        X0 = 40 + i * 440; s.t(X0 + 186, 30, t, 15, GREEN if i == 0 else RED, b=True); X, Y = ring(s, X0, 46, .35, False)
        a = 100; P = lambda u, v: (X(u), Y(v))
        if i == 0: s.l([P(300, 884), P(964, 884), P(964, 100), P(100, 100), P(100, 884), P(274, 884)], GREEN, 6)
        else: s.l([P(300, 884), P(964, 884), P(964, 100), P(100, 100), P(100, 200)], GREEN, 6); s.l([P(100, 230), P(100, 884), P(274, 884)], RED, 6)
        s.c(X(287), Y(884), 13, fill='none', stroke=RED, lw=3); i and s.c(X(100), Y(214), 13, fill='none', stroke=RED, lw=3)
        for n, p in (('rxd', 680), ('clk', 452), ('rst_n', 308)): s.t(X(264), Y(p) + 5, n, 13, RED if i else BLUE, 'start', True)
    s.t(666, 226, 'no supply pad on\nthe red piece', 14, RED, b=True); s.t(226, 226, 'the current takes\nthe other way', 14, GREEN, b=True)

@fig(S + 'supply_way', 900, 290)
def _(s):
    s.r(20, 40, 330, 190, 'n', rx=4, fill='#f8fafc'); s.t(185, 256, 'pad cell p_vccd1', 13.5, b=True); s.r(520, 40, 360, 190, 'n', rx=4, fill='#eff6ff'); s.t(700, 256, 'core', 13.5, b=True)
    s.r(40, 90, 80, 80, 'o', 'bond\npad', 14, rx=2); s.r(180, 56, 40, 158, 'r', rx=0); s.t(205, 135, 'VCCD rail', 13, rot=-90); s.r(300, 100, 50, 60, 'y', 'pin', 13, rx=0); s.r(350, 106, 200, 48, 'y', 'strap, met3', 14, rx=0); s.r(536, 56, 26, 158, 'o', rx=0); s.t(553, 135, 'ring', 13, rot=-90)
    s.l([(120, 130), (176, 130)], RED, 3, True); s.l([(220, 130), (296, 130)], RED, 3, True); s.l([(562, 90), (740, 90)], ORANGE, 6); s.t(650, 80, 'stripe', 13); s.l([(740, 90), (740, 170)], RED, 5); s.l([(660, 172), (850, 172)], BLUE, 5); s.t(850, 164, 'met1 rail', 12.5, a='end') if False else s.t(790, 162, 'rail', 13)
    for x in (670, 760, 810): s.r(x, 178, 36, 28, 'g', 'cell', 11, rx=2, b=False)
    for x, y, n in ((40, 90, 1), (180, 56, 2), (300, 100, 3), (450, 106, 4), (562, 76, 5)): s.num(x, y, n)

@fig(S + 'chip_path', 900, 200)
def _(s):
    x = 30.; k = 840 / 11.62
    for d, n, c in ((2.18, 'clock pad', 'o'), (.44, 'tree', 'n'), (1.75, 'txd_reg', 'b'), (7.25, 'output pad with 10 pF', 'o')): s.r(x, 40, d * k, 60, c, '%.2f' % d, 16, rx=0); s.t(x + d * k / 2, 122, n, 13); x += d * k
    s.t(30, 26, 'From the clock pin to txd: 11.62 ns', 15, a='start', b=True); s.t(30, 170, 'The pads (orange) take 9.43 ns, or 81%. The core takes the rest.', 14, GREY, 'start')
