from draw import *
S = '03_place_and_route/'
RAM = '#7f1d1d'

@fig(S + 'steps', 900, 330)
def _(s):
    T = ('Import', 'Floorplan', 'Power', 'Placement', 'Clock tree', 'Routing'); D = ('a list of cells', 'chip size, RAM position', 'supply for every cell', 'a place for each cell', 'clock for all flip-flops', 'all other wires')
    for i in range(6):
        x, y = 20 + (i % 3) * 296, 14 + (i // 3) * 160; s.t(x + 172, y + 40, '%d. %s' % (i + 1, T[i]), 15.5, a='start', b=True); s.t(x + 172, y + 62, D[i].replace(', ', ',\n').replace(' for ', '\nfor '), 12.5, GREY, 'start')
        if i == 0:
            for j in range(4): s.r(x + 20, y + 20 + j * 27, 120, 21, 'w', ('nor2_1  g3477', 'dfrtp_1  out_reg', 'buf_2  g3012', 'RAM  u_ram')[j], 11, b=False, mono=True, rx=2)
            continue
        s.r(x, y + 4, 160, 132, 'n', rx=2, fill='#ffffff'); s.r(x + 34, y + 16, 112, 74, 'r', 'RAM', 14, rx=1)
        if i >= 2:
            for j in range(4): s.l([(x + 6, y + 22 + j * 34), (x + 154, y + 22 + j * 34)], ORANGE, 3)
            s.r(x + 6, y + 9, 148, 122, 'n', rx=1, fill='none', stroke=ORANGE, lw=3)
        if i >= 3:
            for a, b, w in ((30, 98, 14), (48, 98, 9), (60, 98, 20), (84, 98, 9), (97, 98, 14), (40, 110, 18), (62, 110, 10), (76, 110, 22), (56, 118, 14), (102, 110, 10)): s.r(x + a, y + b, w, 8, 'b', rx=0, lw=1)
        if i >= 4: s.l([(x, y + 106), (x + 112, y + 106)], PURPLE, 2.4); [s.l([(x + q, y + 106), (x + q, y + 114)], PURPLE, 2) for q in (46, 68, 90)]
        if i == 5: [s.l([(x + a, y + 90), (x + a, y + 100 + (a % 3) * 8), (x + a + 12, y + 100 + (a % 3) * 8)], GREEN, 1.6) for a in range(42, 130, 11)]

@fig(S + 'metal_stack', 900, 370)
def _(s):
    s.t(215, 28, 'Cut through the chip', 15, b=True); s.t(610, 28, 'From above', 15, b=True)
    L = (('met5', 50, 26, 96, ORANGE, 'h', '1.60', '0.0285'), ('met4', 104, 22, 30, RED, 'v', '0.30', '0.047'), ('met3', 152, 22, 30, '#ca8a04', 'h', '0.30', '0.047'), ('met2', 200, 14, 16, GREEN, 'v', '0.14', '0.125'), ('met1', 240, 14, 16, BLUE, 'h', '0.14', '0.125'), ('li1', 278, 10, 16, PURPLE, 'v', '0.17', '12.8'))
    for n, y, h, w, c, d, wd, rs in L:
        s.t(62, y + h - 3, n, 14, a='end', b=True, c=c)
        if d == 'h': s.r(80, y, 270, h, 'n', rx=1, fill=c, stroke=c)
        else: [s.r(px, y, w, h, 'n', rx=1, fill=c, stroke=c) for px in (100, 180, 260, 320)[:4] if px + w < 352]
    for y1, y2, px, w in ((76, 104, 185, 20), (126, 152, 187, 14), (174, 200, 183, 9), (214, 240, 183, 9), (254, 278, 183, 9)): s.r(px, y1, w, y2 - y1, 'n', rx=0, fill='#475569', stroke='#475569')
    s.t(215, 146, 'via', 12.5, GREY, 'start'); s.r(80, 306, 270, 30, 'n', 'transistors', 13, rx=1)
    for i, (n, y, h, w, c, d, wd, rs) in enumerate(L):
        yy = 60 + i * 50; s.t(420, yy + 6, n, 14, c, 'start', True)
        if d == 'h': [s.l([(480, yy - 8 + j * 9), (580, yy - 8 + j * 9)], c, 4) for j in range(3 if n != 'met5' else 1)] if n != 'met5' else s.l([(480, yy), (580, yy)], c, 13)
        else: [s.l([(492 + j * 19, yy - 17), (492 + j * 19, yy + 17)], c, 4) for j in range(5)]
        s.t(610, yy + 6, ('horizontal' if d == 'h' else 'vertical'), 13.5, a='start'); s.t(700, yy + 6, 'width %s um' % wd, 13, GREY, 'start'); s.t(805, yy + 6, '%s ohm' % rs, 13, GREY, 'start')
    s.t(845, 350, 'resistance per square', 12, GREY, 'end')

@fig(S + 'rows_sites', 900, 330)
def _(s):
    x0, st, y0, h = 60, 21, 60, 62; N = 37
    for r in range(3):
        y = y0 + r * h; s.r(x0, y, N * st, h, 'n', rx=0, fill='#ffffff', lw=1)
        for i in range(1, N): s.l([(x0 + i * st, y), (x0 + i * st, y + h)], '#94a3b8', .4)
    def cell(r, c, n, t, k): s.r(x0 + c * st + 1, y0 + r * h + 5, n * st - 2, h - 10, k, t, 13, rx=2, mono=True)
    cell(0, 2, 3, 'nor2', 'g'); cell(0, 5, 20, 'dfrtp_1: 20 sites', 'b'); cell(0, 28, 6, 'a22o', 'g'); cell(1, 0, 20, 'dfrtp_1', 'b'); cell(1, 22, 3, 'inv', 'g'); cell(1, 26, 10, 'mux2', 'g'); cell(2, 4, 3, 'nor2', 'g'); cell(2, 9, 20, 'dfrtp_1', 'b'); cell(2, 30, 4, 'buf', 'g')
    for r in range(4): s.l([(x0, y0 + r * h), (x0 + N * st, y0 + r * h)], (RED, GREY)[r % 2], 6); s.t(x0 + N * st + 8, y0 + r * h + 5, ('VPWR', 'VGND')[r % 2], 11.5, (RED, GREY)[r % 2], 'start')
    s.vdim(38, y0 + 3, y0 + h - 3, '', INK); s.t(30, y0 + h / 2 + 5, '2.72', 12.5, a='end'); s.dim(x0 + 2 * st, x0 + 5 * st, 40, '3 sites', INK)
    s.dim(x0, x0 + st, 262, '', INK); s.t(x0 + 30, 267, 'one site, 0.46 um', 13, a='start')
    s.t(60, 300, 'Every second row is upside down, so two rows share one rail. The supply of a cell comes from the rails above and below it.', 13, GREY, 'start')

@fig(S + 'floorplan_dims', 900, 440)
def _(s):
    k = .72; X = lambda u: 70 + u * k; Y = lambda u: 408 - u * k
    def b(x1, y1, x2, y2, *a, **q): s.r(X(x1), Y(y2), (x2 - x1) * k, (y2 - y1) * k, *a, **q)
    b(0, 0, 592, 512, 'w', rx=0, dash='6 4'); b(16, 16, 576, 496, 'b', rx=0, fill='#eff6ff'); b(72, 87, 567.8, 500.5, 'r', rx=0, fill='#fecaca', lw=0); b(80, 95, 559.8, 492.5, 'r', 'u_ram', 18, rx=0, sub='479.78 x 397.50 um')
    for i in range(20): s.r(X(170 + i * 15), Y(99), 5, 5, 'y', rx=0, lw=1)
    s.t(X(330), Y(113), 'data pins', 12.5, INK); s.t(X(330), Y(45), 'space for the cells', 14, BLUE, b=True)
    s.dim(X(0), X(592), 424, '', GREY); s.t(X(592) + 14, 428, '592 um', 13, GREY, 'start'); s.vdim(52, Y(512), Y(0), ''); s.t(46, 230, '512 um', 13, GREY, rot=-90)
    T = 530
    for i, (y, a, t) in enumerate(((60, 512, 'chip edge'), (112, 470, 'core: 560 x 480 um, filled with rows'), (164, 400, 'halo: 8 um around the RAM, no cells here'))): s.t(T + 20, y, t, 14, a='start')
    s.l([(T + 14, 55), (X(592) + 2, 55)], GREY, 1.4, True); s.l([(T + 14, 107), (X(573), 107)], BLUE, 1.4, True); s.l([(T + 14, 159), (X(564), 159)], RED, 1.4, True); s.dot(X(80), Y(95), INK, 5); s.t(X(84), Y(70), '80, 95', 12.5, INK, 'start')
    s.t(T + 20, 216, '16 um between chip edge and core:\nthe power ring goes there', 14, GREY, 'start')

@fig(S + 'tap_cells', 900, 300)
def _(s):
    s.t(210, 30, 'Where the tap cells are', 15, b=True); s.t(660, 30, 'What a tap cell does', 15, b=True)
    for r in range(5):
        y = 50 + r * 38; s.r(30, y, 360, 32, 'n', rx=0, fill='#ffffff', lw=1); s.r(30, y, 12, 32, 'p', rx=0); s.r(378, y, 12, 32, 'p', rx=0)
        for c in range(3): px = 90 + c * 110 + (55 if r % 2 else 0); px < 355 and s.r(px, y, 14, 32, 'o', rx=0)
    s.r(40, 252, 14, 18, 'o', rx=0); s.t(62, 266, 'tap cell', 13, a='start'); s.r(140, 252, 14, 18, 'p', rx=0); s.t(162, 266, 'end cap', 13, a='start'); s.t(240, 266, 'shifted in every second row', 13, GREY, 'start')
    s.r(450, 150, 420, 96, 'n', rx=0, fill='#e2e8f0'); s.t(560, 236, 'p substrate', 13); s.r(660, 150, 190, 64, 'b', rx=0, fill='#bfdbfe'); s.t(760, 206, 'n-well', 13)
    for x, t, k in ((480, 'n+', 'g'), (530, 'n+', 'g'), (600, 'p+', 'o'), (680, 'n+', 'o'), (750, 'p+', 'r'), (800, 'p+', 'r')): s.r(x, 150, 34, 18, k, t, 11, rx=1, b=False)
    s.r(516, 138, 13, 8, 'n', rx=0, fill=RED); s.r(786, 138, 13, 8, 'n', rx=0, fill=RED); s.t(522, 126, 'NMOS', 12.5); s.t(792, 126, 'PMOS', 12.5)
    s.l([(617, 150), (617, 88)], GREY, 2.4); s.l([(697, 150), (697, 88)], RED, 2.4); s.t(612, 78, 'VGND', 13, GREY, 'end'); s.t(702, 78, 'VPWR', 13, RED, 'start'); s.t(657, 268, 'The two orange contacts hold both wells at the right voltage.', 13, GREY); s.t(657, 126, 'tap', 13, ORANGE, b=True)

@fig(S + 'power_path', 900, 330)
def _(s):
    s.r(20, 40, 520, 26, 'o', 'ring and stripe on met5', 13, rx=0); s.r(230, 100, 60, 30, 'r', 'met4', 13, rx=0); s.r(238, 150, 44, 22, 'y', 'met3', 12, rx=0); s.r(238, 192, 44, 20, 'g', 'met2', 12, rx=0); s.r(60, 236, 440, 18, 'b', 'met1 rail of one row', 12.5, rx=0)
    for y1, y2 in ((66, 100), (130, 150), (172, 192), (212, 236)): s.r(252, y1, 16, y2 - y1, 'n', rx=0, fill='#475569')
    for x in (90, 170, 330, 420): s.r(x, 270, 60, 40, 'n', 'cell', 13); s.l([(x + 30, 254), (x + 30, 270)], BLUE, 2)
    s.l([(40, 28), (258, 28)], RED, 2.4, True); s.t(150, 20, 'current', 13, RED); s.l([(300, 80), (300, 226)], RED, 2.4, True); s.l([(300, 228), (440, 228)], RED, 2.4, True); s.t(312, 150, 'vias', 13, GREY, 'start')
    s.t(590, 34, 'Voltage on the way', 15, a='start', b=True); s.l([(600, 60), (600, 280)], INK, 2); s.l([(600, 280), (870, 280)], INK, 2); s.t(735, 304, 'way from the pin to the cell', 13, GREY)
    s.l([(600, 76), (690, 96), (720, 122), (860, 150)], BLUE, 3); s.l([(600, 76), (870, 76)], GREY, 1.2, dash='4 4'); s.t(866, 68, '1.8 V', 13, GREY, 'end'); s.l([(600, 210), (870, 210)], RED, 1.5, dash='6 4'); s.t(866, 230, 'limit: 5% lower', 13, RED, 'end'); s.vdim(850, 78, 146, 'drop', INK, 'end')

@fig(S + 'congestion', 900, 270)
def _(s):
    D = ((3, 5, 6, 4), (6, 9, 12, 7), (4, 7, 8, 5)); 
    for r in range(3):
        for c in range(4):
            v = D[r][c]; k = 'r' if v > 10 else 'y' if v >= 8 else 'g'; s.r(40 + c * 90, 36 + r * 66, 88, 64, k, '%d / 10' % v, 16, rx=0)
    s.t(220, 256, 'wires that want to cross / tracks', 13, GREY); s.r(480, 60, 30, 24, 'g'); s.t(524, 77, 'there is room', 14, a='start'); s.r(480, 100, 30, 24, 'y'); s.t(524, 117, 'almost full', 14, a='start'); s.r(480, 140, 30, 24, 'r'); s.t(524, 157, 'overflow: two wires must go somewhere else', 14, a='start')
    s.t(480, 200, 'A few red tiles are normal. Many red tiles next to\neach other mean detours, and later violations.', 13.5, GREY, 'start')

@fig(S + 'clock_skew', 900, 350)
def _(s):
    s.t(60, 56, 'clk pin', 14, b=True); s.l([(60, 66), (60, 90), (420, 90)], ORANGE, 2.4)
    for i, x in enumerate((100, 260, 420)):
        s.l([(x, 90), (x, 112)], ORANGE, 2.4); s.path('M%g,112 h34 l-17,30 Z' % (x - 17), ORANGE, 1.6, LORANGE); s.l([(x, 142), (x, 166)], ORANGE, 2.2); s.l([(x - 48, 166), (x + 48, 166)], ORANGE, 2.2)
        for j in range(4): px = x - 48 + j * 32; s.l([(px, 166), (px, 182)], ORANGE, 2); s.r(px - 12, 182, 24, 28, 'b', 'FF' if not (i == 2 and j == 3) else '', 11, rx=2)
        if i == 2: s.r(x + 36, 182, 30, 28, 'r', 'RAM', 10.5, rx=2)
    s.t(505, 134, '10 buffers in our design', 13, GREY, 'start'); s.t(260, 236, '140 flip-flops and the RAM', 13, GREY)
    x0 = 120; f = lambda t: x0 + t * 2300; s.l([(x0, 300), (840, 300)], INK, 2, True); s.t(x0, 322, '0: clock at the pin', 13, GREY); 
    for t in (.254, .258, .262, .265, .268, .270, .274, .279, .292): s.dot(f(t), 300, RED if t == .292 else BLUE, 5)
    s.dim(x0, f(.254), 278, 'insertion delay, 0.254 ns', INK); s.dim(f(.254), f(.292), 278, 'skew, 0.038 ns', RED); s.t(f(.254), 322, 'earliest', 12.5, GREY); s.t(f(.292), 322, 'latest', 12.5, GREY)

@fig(S + 'hold_race', 900, 330)
def _(s):
    s.ff(70, 40, 's1'); s.ff(260, 40, 's2'); s.l([(134, 61), (256, 61)], BLUE, 2.4, True); s.t(195, 50, 'only a wire', 12.5, GREY); s.l([(30, 140), (240, 140), (240, 98), (260, 98)], ORANGE, 2); s.l([(50, 140), (50, 98), (70, 98)], ORANGE, 2); s.t(34, 160, 'clk', 13, mono=True)
    s.t(400, 60, 'Both flip-flops see the same clock edge.\nThe new value from s1 must not reach s2\nbefore s2 has stored the old one.', 14.5, a='start')
    x0 = 110; f = lambda t: x0 + t * 1700; s.l([(x0, 300), (840, 300)], INK, 2, True); s.t(x0, 320, '0', 13, GREY); s.t(840, 320, 'time in ns', 13, GREY)
    s.t(x0 - 10, 215, 'D of s2', 13, a='end'); s.bus(x0, f(.365), 198, 'old value', k='n'); s.bus(f(.365), 830, 198, 'new value')
    s.r(f(.108), 236, f(.208) - f(.108), 24, 'r', 'uncertainty', 12.5, rx=0); s.dim(f(.208), f(.365), 248, 'slack 0.158', GREEN, False)
    for t, n, d in ((.115, '', 0), (.208, '0.208', 0), (.365, '0.365', 0)): s.l([(f(t), 190), (f(t), 304)], GREY, 1.2, dash='4 4'); s.t(f(t), 320, n, 12.5, GREY)
    s.t(f(.115), 320, '0.12: clock edge', 12.5, GREY)

@fig(S + 'routing_steps', 900, 320)
def _(s):
    s.t(210, 28, 'Global routing: which tiles?', 15, b=True); s.t(670, 28, 'Detailed routing: which track?', 15, b=True)
    P = ((0, 0), (0, 1), (1, 1), (2, 1), (2, 2), (2, 3))
    for r in range(4):
        for c in range(5): s.r(50 + c * 64, 46 + r * 58, 62, 56, 'g' if (r, c) in P else 'n', rx=0, fill=None if (r, c) in P else '#ffffff', lw=1)
    s.dot(81, 74, RED, 7); s.dot(273, 190, RED, 7); s.l([(81, 74), (145, 74), (145, 190), (273, 190)], GREEN, 4)
    for i in range(12): s.l([(500, 56 + i * 20), (850, 56 + i * 20)], '#94a3b8', .7, dash='2 4')
    for i in range(17): s.l([(510 + i * 21, 46), (510 + i * 21, 286)], '#94a3b8', .7, dash='2 4')
    s.l([(531, 76), (678, 76)], BLUE, 8); s.l([(678, 76), (678, 236)], GREEN, 8); s.l([(678, 236), (825, 236)], BLUE, 8)
    s.l([(531, 116), (615, 116)], BLUE, 8); s.l([(615, 116), (615, 276)], GREEN, 8); s.l([(741, 56), (741, 196), ], GREEN, 8); s.l([(741, 196), (846, 196)], BLUE, 8)
    for x, y in ((678, 76), (678, 236), (615, 116), (741, 196)): s.r(x - 7, y - 7, 14, 14, 'n', rx=0, fill='#1f2937')
    s.t(500, 310, 'blue: met1    green: met2    black: via', 13, GREY, 'start'); s.t(50, 310, 'red: the two pins of the net', 13, GREY, 'start')

@fig(S + 'wire_rc', 900, 330)
def _(s):
    s.t(20, 30, 'The wire of ram_dout[6]', 15, a='start', b=True)
    s.r(20, 60, 90, 60, 'r', 'RAM pin', 13); s.r(110, 78, 330, 24, 'r', 'met4, 20.46 um', 13, rx=0); s.r(420, 102, 16, 34, 'n', rx=0, fill='#475569'); s.r(410, 136, 70, 22, 'y', 'met3', 12, rx=0); s.r(456, 158, 14, 30, 'n', rx=0, fill='#475569'); s.r(446, 188, 230, 16, 'g', 'met2, 13.71 um', 12.5, rx=0); s.r(660, 204, 10, 24, 'n', rx=0, fill='#475569'); s.r(610, 228, 110, 44, 'b', 'or2_0', 14, mono=True)
    s.t(500, 152, '1.61 um', 12.5, GREY, 'start'); s.t(560, 90, 'R = length / width x ohm per square\n    = 3.2 + 0.3 + 12.2 + vias, about 30 ohm', 14, a='start', mono=False)
    s.t(20, 240, 'The same wire for the timing tool', 15, a='start', b=True); s.buf(40, 262, k='r'); s.l([(74, 279), (120, 279)]); s.l([(120, 279), (126, 270), (138, 288), (150, 270), (162, 288), (174, 270), (180, 279), (330, 279)]); s.t(150, 312, '30 ohm', 13); s.l([(240, 279), (240, 292)]); s.l([(226, 292), (254, 292)], INK, 2.6); s.l([(226, 299), (254, 299)], INK, 2.6); s.gnd(240, 312); s.l([(240, 299), (240, 312)]); s.t(264, 303, '5.7 fF', 13, a='start'); s.buf(330, 262, k='b')
    s.t(400, 312, '30 ohm x 5.7 fF = 0.17 ps', 14, GREY, 'start')

@fig(S + 'antenna', 900, 310)
def _(s):
    for i, t in enumerate(('The problem', 'Repair 1: a higher layer', 'Repair 2: a diode')):
        x = 20 + i * 296; s.t(x + 135, 28, t, 15, b=True); s.r(x, 236, 270, 34, 'n', 'silicon', 13, rx=0, fill='#e2e8f0'); s.r(x + 30, 226, 40, 8, 'n', rx=0, fill='#f59e0b', stroke='#b45309'); s.r(x + 30, 206, 40, 20, 'r', 'gate', 11.5, rx=0, b=False); s.r(x + 45, 150, 10, 56, 'n', rx=0, fill='#475569')
        if i: s.l([(x + 282 - 296 - 0, 40), (x + 282 - 296, 290)], LINE, 1)
        if i != 1: s.r(x + 40, 130, 220, 20, 'b', 'long wire on met2', 12.5, rx=0)
        else: s.r(x + 40, 130, 40, 20, 'b', rx=0); s.r(x + 110, 130, 150, 20, 'b', 'long wire', 12.5, rx=0); s.r(x + 64, 100, 10, 30, 'n', rx=0, fill='none', dash='3 3'); s.r(x + 116, 100, 10, 30, 'n', rx=0, fill='none', dash='3 3'); s.r(x + 56, 80, 80, 20, 'w', 'met3', 12, rx=0, dash='4 3')
        for j in range(4): s.t(x + 130 + j * 34, 118, '+', 19, RED, b=True) if i != 1 else s.t(x + 160 + j * 28, 118, '+', 19, RED, b=True)
    s.l([(40, 190), (40, 224)], RED, 2.4, True); s.t(92, 195, 'charge breaks\nthe thin oxide', 12.5, RED, 'start'); s.t(388 + 20, 192, 'met3 comes later. Until then\nthe charge cannot reach the gate.', 12, GREY, 'start')
    s.r(740, 218, 46, 18, 'g', 'diode', 11, rx=0, b=False); s.r(758, 150, 10, 68, 'n', rx=0, fill='#475569'); s.l([(780, 160), (780, 212)], GREEN, 2.4, True); s.t(792, 190, 'charge\nflows off', 12.5, GREEN, 'start'); s.t(155, 294, 'thin oxide in yellow', 12, GREY)

@fig(S + 'open_short', 900, 270)
def _(s):
    for i, (t, a, b) in enumerate((('Open: something is missing', 'DRC finds nothing', 'Connectivity finds it'), ('Short: something is too much', 'DRC finds it', 'LVS finds it too'))):
        x = 30 + i * 450; s.t(x + 190, 32, t, 15.5, b=True)
        for y in (70, 130): s.r(x, y, 390, 18, 'b', rx=0, fill='#93c5fd')
        s.t(x + 6, 62, 'ram_dout[5]', 12, GREY, 'start', mono=True); s.t(x + 6, 122, 'ram_dout[6]', 12, GREY, 'start', mono=True)
        if i == 0: s.r(x + 200, 127, 40, 24, 'w', rx=0, lw=0); s.c(x + 220, 139, 30, fill='none', stroke=RED, lw=2.5)
        else: s.r(x + 206, 86, 20, 46, 'r', rx=0, fill='#fca5a5'); s.c(x + 216, 110, 36, fill='none', stroke=RED, lw=2.5)
        s.t(x + 190, 200, a, 14, RED if i == 0 else GREEN); s.t(x + 190, 226, b, 14, GREEN)
    s.l([(450, 20), (450, 250)], LINE, 1)

@fig(S + 'experiments', 900, 330)
def _(s):
    E = (('normal', 0, 26, 'n', 0), ('ram_bottom', 1, 26, 'n', 0), ('ram_flipped', 1, 26, 'f', 0), ('tight', 0, 14, 'n', 14), ('too_small', 0, 7, 'n', 21)); R = ('7.800 ns', '5.852 ns', '7.876 ns', '7.827 ns', '-2.752 ns'); W = ('19,788 um', '49,095 um', '19,654 um', '21,622 um', '81,454 um')
    for i, (n, bot, sp, o, cut) in enumerate(E):
        x = 18 + i * 176; H = 150 - cut; y = 50 + cut; s.t(x + 80, 32, n, 14, b=True, mono=True); s.r(x, y, 160, H, 'w', rx=1); ry = y + H - 118 - 3 if bot else y + 3; s.r(x + 26, ry, 128, 114 if not cut else 114, 'r', 'RAM', 14, rx=1)
        py = ry + (110 if o == 'n' else -2); [s.r(x + 40 + j * 11, py, 5, 6, 'y', rx=0, lw=1) for j in range(10)]
        if n == 'ram_bottom': s.r(x + 3, y + 60, 20, 78, 'b', rx=1); s.path('M%g,%g v8 h-70' % (x + 100, py + 4), RED, 2); s.l([(x + 157, y + 60), (x + 157, y + 145)], RED, 2)
        elif o == 'f': s.r(x + 40, y + 6, 104, 14, 'b', rx=1)
        else: s.r(x + 36, y + 120, 112, max(5, H - 124 if cut else 20), 'b', rx=1)
        s.t(x + 80, 226, 'slack ' + R[i], 13.5, RED if i in (1, 4) else GREEN, b=True); s.t(x + 80, 248, 'wire ' + W[i], 13, GREY)
    for x, k, t in ((30, 'y', 'data pins of the RAM'), (250, 'b', 'our cells')): s.r(x, 282, 14, 14, k, rx=1); s.t(x + 22, 294, t, 13, a='start')
    s.l([(380, 289), (404, 289)], RED, 2); s.t(412, 294, 'long wires', 13, a='start')
