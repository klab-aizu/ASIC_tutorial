from draw import *
S = '05_timing_power/'

@fig(S + 'files', 900, 320)
def _(s):
    R = (('b', 'uart_sram.v', 'which cells, and how they are connected', 'Innovus'), ('o', '*.db', 'delay and power of every cell', 'converted from .lib'), ('g', 'uart_sram.spef', 'resistance and capacitance of every wire', 'Innovus'), ('p', 'uart_sram.sdc', 'clock period, delays outside the chip', 'you'), ('y', 'uart_sram.saif', 'how often each wire changes, for power', 'ModelSim'))
    for i, (k, f, w, src) in enumerate(R):
        y = 16 + i * 60; s.t(150, y + 30, src, 13, GREY, 'end'); s.l([(156, y + 25), (176, y + 25)], LINE, 1.6, True); s.r(180, y, 330, 50, k, f, 14.5, sub=w, mono=True); s.l([(510, y + 25), (560, y + 25), (560, 161), (606, 161)], INK, 1.8, i == 0)
    s.r(610, 116, 130, 90, 'n', 'PrimeTime', 16); s.l([(740, 161), (776, 161)], INK, 2.4, True); s.r(780, 90, 100, 60, 'g', 'Slack', 15); s.r(780, 172, 100, 60, 'g', 'Power', 15)

@fig(S + 'rc005', 900, 290)
def _(s):
    X, Y = 110, lambda v: 240 - v / 1.95 * 200
    s.l([(X, 240), (560, 240)], INK, 2, True); s.l([(X, 240), (X, 26)], INK, 2, True); s.t(330, 268, 'time', 13, GREY)
    for v, n, c in ((1.8, '1.80 V, full swing of the RAM library', GREY), (1.62, '1.62 V: the RAM library waits for this', RED), (1.60, '', BLUE)): s.l([(X, Y(v)), (560, Y(v))], c, 1.4, dash='6 4'); n and s.t(574, Y(v) + (2 if v > 1.7 else -2), n, 13.5, c, 'start')
    s.l([(X, 240), (180, 240), (340, Y(1.6)), (556, Y(1.6))], BLUE, 3); s.t(574, Y(1.6) + 20, '1.60 V: our cell never gets higher', 13.5, BLUE, 'start'); s.t(574, 170, 'The line is never crossed, so PrimeTime\ncannot measure the end of the edge.', 13.5, GREY, 'start')
    s.t(X - 12, 244, '0 V', 12.5, GREY, 'end'); s.t(355, 150, 'signal in the slow corner', 13, BLUE, 'start')

@fig(S + 'path_types', 900, 330)
def _(s):
    s.r(150, 20, 600, 290, 'n', fill='#f8fafc', rx=10); s.t(166, 44, 'uart_sram', 14, a='start', b=True, mono=True)
    s.ff(220, 70, 's1'); s.ff(400, 70, ''); s.ff(590, 70, ''); s.cloud(488, 76, 80, 34, 'gates')
    s.l([(90, 91), (216, 91)], RED, 2.4, True, '6 4'); s.t(84, 96, 'rxd', 13, a='end', mono=True); s.t(186, 126, 'false path', 13, RED); s.l([(284, 91), (396, 91)], GREEN, 2.4, True); s.l([(464, 91), (486, 91)], GREEN, 2.4); s.l([(568, 91), (586, 91)], GREEN, 2.4, True); s.l([(654, 91), (810, 91)], GREEN, 2.4, True); s.t(818, 96, 'txd', 13, a='start', mono=True)
    s.r(360, 200, 150, 90, 'o', 'RAM', 16); s.l([(622, 146), (622, 225), (514, 225)], GREEN, 2.4, True); s.l([(360, 225), (330, 225), (330, 180), (434, 180), (434, 150)], GREEN, 2.4, True); s.t(320, 215, 'data', 12.5, GREY, 'end')
    s.l([(240, 262), (356, 262)], GREY, 2.4, True, '3 4'); s.t(232, 267, '0 or 1', 13, GREY, 'end'); s.t(294, 288, 'second port, wmask0', 12, GREY)
    for i, (c, d, t) in enumerate(((GREEN, None, 'checked: 181'), (RED, '6 4', 'false path: 1'), (GREY, '3 4', 'constant: 13'))): y = 215 + i * 28; s.l([(560, y + 24), (590, y + 24)], c, 2.4, dash=d); s.t(600, y + 29, t, 13, a='start')

@fig(S + 'corner_slack', 900, 290)
def _(s):
    s.t(230, 28, 'Setup slack (ns)', 15, b=True); s.t(680, 28, 'Hold slack (ns)', 15, b=True); s.l([(450, 16), (450, 274)], LINE, 1)
    for i, (n, a, b) in enumerate((('ss 100 °C 1.60 V', 7.817, .715), ('tt 25 °C 1.80 V', 8.581, .310), ('ff -40 °C 1.95 V', 8.943, .165))):
        y = 60 + i * 62; s.t(20, y + 25, n, 13, a='start'); s.r(150, y, a * 25, 38, 'r' if i == 0 else 'g', '%.3f' % a, 14, rx=2); s.r(480, y, b * 480, 38, 'r' if i == 2 else 'g', None, rx=2); s.t(490 + b * 480, y + 25, '%.3f' % b, 14, a='start', b=True)
    s.t(250, 268, 'worst in the slow corner', 13.5, RED); s.t(680, 268, 'worst in the fast corner', 13.5, RED)

@fig(S + 'crpr', 900, 300)
def _(s):
    s.l([(40, 150), (120, 150)], ORANGE, 2.4); s.t(34, 155, 'clk', 13, a='end', mono=True); s.buf(120, 125, 50, 50); s.l([(170, 150), (220, 150)], ORANGE, 2.4); s.l([(220, 70), (220, 236)], ORANGE, 2.4); s.dot(220, 150, ORANGE); s.l([(220, 80), (300, 80)], ORANGE, 2.4, True); s.l([(220, 226), (300, 226)], ORANGE, 2.4, True)
    s.r(304, 40, 80, 66, 'b', 's1', 15, mono=True); s.r(304, 186, 80, 66, 'b', 's2', 15, mono=True); s.path('M384,60 C440,60 440,206 388,206', BLUE, 2.4, arrow=True); s.t(146, 112, 'one buffer', 13, b=True)
    s.t(146, 196, '-5% for s1,\n+5% for s2', 13, RED); s.t(470, 60, 'Hold: worst case is an early start at s1\nand a late clock at s2.', 14, a='start'); s.t(470, 116, 'But both use the same buffer. It cannot\nbe fast and slow in the same moment.', 14, a='start')
    for i, (v, n, k) in enumerate(((.165, 'no derate', 'g'), (.141, '5%, difference counted twice', 'r'), (.152, '5%, with the correction', 'b'))): y = 172 + i * 38; s.r(470, y, v * 1000, 28, k, '%.3f' % v, 13, rx=2); s.t(480 + v * 1000, y + 19, n, 13, a='start')

@fig(S + 'failing_path', 900, 240)
def _(s):
    x = 30.; k = 840 / 5.965; s.t(30, 30, 'The slowest path at 6.4 ns: 5.97 ns through the cells', 15, a='start', b=True)
    for d, n, t, c in ((1.41, 'state_reg[1]', 'dfrbp_1', 'b'), (.99, 'g3683', 'nor2_1', 'n'), (.44, 'g3675', 'nand2', 'n'), (.76, 'g3668', 'or2_2', 'n'), (.74, 'g3536', 'o21a_1', 'n'), (.94, 'FE_OFC43', 'clkbuf_2', 'r'), (.685, '2 gates', '', 'n')):
        w = d * k; s.r(x, 56, w, 56, c, '%.2f' % d, 15, rx=0); s.t(x + w / 2, 134, n, 12, mono=n[0] in 'gsF'); s.t(x + w / 2, 153, t, 12, GREY, mono=True); x += w
    s.l([(30, 172), (30 + 5.28 * k, 172)], INK, 1.5); s.t(30 + 2.64 * k, 194, 'in all 23 failing paths', 13); s.t(30 + 5.28 * k + 6, 194, 'different', 13, GREY, 'start'); s.t(30, 224, 'The red cell is only a buffer, and still one of the slowest. That makes it a good place to start.', 13.5, GREY, 'start')

@fig(S + 'eco_loop', 900, 250)
def _(s):
    for x, k, a, b in ((20, 'b', 'PrimeTime', 'find the common cell'), (245, 'b', 'PrimeTime', 'try size_cell in memory'), (470, 'o', 'Innovus', 'ecoChangeCell, ecoRoute'), (695, 'g', 'PrimeTime', 'check both corners again')): s.r(x, 60, 185, 70, k, a, sub=b)
    for x, t in ((205, ''), (430, ''), (655, '')): s.l([(x, 95), (x + 36, 95)], INK, 2.4, True)
    for x, t, c in ((112, '-0.141 ns', RED), (337, '0.092 ns', BLUE), (787, '0.090 ns', GREEN)): s.t(x, 46, t, 15, c, b=True)
    s.t(337, 154, 'only a prediction', 13, GREY); s.t(562, 154, 'the wires really move', 13, GREY); s.path('M787,134 C787,240 112,240 112,136', GREY, 2, arrow=True, dash='6 4'); s.t(450, 188, 'still a violation: once more', 13, GREY)

@fig(S + 'power_kinds', 900, 350)
def _(s):
    for i, t in enumerate(('Switching', 'Internal', 'Leakage')):
        x = 20 + i * 296; i and s.l([(x - 10, 16), (x - 10, 334)], LINE, 1); s.t(x + 135, 32, t, 16, b=True); X = x + 110
        s.l([(X - 50, 56), (X + 60, 56)], RED, 3); s.l([(X, 56), (X, 70)]); s.fet(X, 70, True); s.fet(X, 160); s.l([(X, 130), (X, 160)]); s.l([(X, 220), (X, 240)]); s.l([(X - 50, 240), (X + 110, 240)], GREY, 3); s.l([(X - 44, 100), (X - 44, 190)]); s.l([(X, 145), (X + 90, 145)]); s.l([(X + 90, 145), (X + 90, 184)]); s.l([(X + 74, 184), (X + 106, 184)], INK, 2.6); s.l([(X + 74, 192), (X + 106, 192)], INK, 2.6); s.l([(X + 90, 192), (X + 90, 240)]); s.t(X + 112, 194, 'C', 14, a='start')
        if i == 0: s.path('M%g,62 L%g,136 L%g,136 L%g,176' % (X + 12, X + 12, X + 80, X + 80), RED, 3, arrow=True)
        if i == 1: s.path('M%g,62 L%g,232' % (X + 12, X + 12), RED, 3, arrow=True)
        if i == 2: s.path('M%g,62 L%g,232' % (X + 12, X + 12), RED, 2, arrow=True, dash='2 6')
        s.t(x + 135, 276, ('the wire and the next gates\nare charged: C x V² x f', 'both transistors conduct for a\nmoment, and nodes inside charge', 'a little current flows, even\nwhen nothing changes')[i], 13)
        s.t(x + 135, 326, ('only when the output changes', 'only when something changes', 'all the time')[i], 13, GREY)

@fig(S + 'power_share', 900, 210)
def _(s):
    k = 840 / 1378.5; s.t(30, 32, 'Normal design: 1379 uW', 15, a='start', b=True)
    s.r(30, 50, 968.5 * k, 60, 'o', 'RAM  968.5', 16, rx=0); s.r(30 + 968.5 * k, 50, 401.9 * k, 60, 'b', 'clock  401.9', 16, rx=0); s.r(30 + 1370.4 * k, 50, 8.1 * k, 60, 'g', rx=0, fill=GREEN)
    s.l([(866, 148), (868, 114)], GREEN, 1.8, True); s.t(872, 166, 'registers and logic, the part that does the work: 8.1 uW', 14, GREEN, 'end'); s.t(30, 166, 'RAM and clock: 99.4%', 14, GREY, 'start')

@fig(S + 'clock_gate', 900, 310)
def _(s):
    s.t(210, 30, 'Without a clock gate', 15, b=True); s.t(680, 30, 'With a clock gate', 15, b=True); s.l([(440, 16), (440, 294)], LINE, 1)
    s.mux(120, 80, h=84, k='n'); s.ff(230, 92, 'register'); s.l([(150, 113), (226, 113)], BLUE, 2.4, True); s.l([(60, 104), (120, 104)], BLUE, 2.4); s.t(54, 109, 'new', 13, a='end'); s.l([(294, 113), (350, 113), (350, 210), (90, 210), (90, 140), (120, 140)], RED, 2.4); s.t(222, 228, 'the old value goes around', 12.5, RED, 'start'); s.l([(135, 60), (135, 87)]); s.t(135, 54, 'enable', 13); s.l([(60, 262), (212, 262), (212, 143), (230, 143)], ORANGE, 2.4); s.t(54, 267, 'clk', 13, a='end', mono=True); s.t(230, 267, 'an edge in every cycle', 13, ORANGE, 'start')
    s.ff(760, 92, 'register'); s.l([(560, 113), (756, 113)], BLUE, 2.4, True); s.t(554, 118, 'new', 13, a='end'); s.r(520, 172, 190, 110, 'y', rx=8); s.t(615, 298, 'sky130_fd_sc_hd__dlclkp', 11.5, GREY, mono=True); s.r(540, 186, 58, 40, 'w', 'latch', 13); s.and2(640, 206, 46, 44); s.l([(490, 206), (536, 206)]); s.t(486, 198, 'enable', 12.5, a='end'); s.l([(598, 206), (618, 206), (618, 218), (640, 218)]); s.l([(490, 256), (612, 256), (612, 238), (640, 238)], ORANGE, 2.4); s.l([(569, 256), (569, 230)], ORANGE, 2); s.t(484, 261, 'clk', 13, a='end', mono=True); s.l([(686, 228), (735, 228), (735, 143), (760, 143)], ORANGE, 2.4); s.t(742, 200, 'edges only\nwhen needed', 13, ORANGE, 'start')

@fig(S + 'gate_glitch', 900, 290)
def _(s):
    x, st = 190, 40
    R = (('clk', '0110011001100110', ORANGE), ('enable', '0000001111000000', INK), ('AND gate alone', '0000001001000000', RED), ('latch output', '0000000111100000', GREY), ('clock gate', '0000000001100000', GREEN))
    for i, (n, b, c) in enumerate(R): y = 26 + i * 50; s.t(x - 16, y + 18, n, 14, c, 'end', i in (2, 4)); s.wave(x, y, b, st, 24, c)
    s.c(x + 6.5 * st, 138, 24, fill='none', stroke=RED); s.c(x + 9.5 * st, 138, 24, fill='none', stroke=RED); s.t(x + 11 * st, 130, 'two pulses that are too short', 13, RED, 'start'); s.t(x + 11 * st + 10, 234, 'one whole pulse', 13, GREEN, 'start'); s.t(x, 282, 'The latch only lets the enable through while clk is 0.', 13, GREY, 'start')

@fig(S + 'power_results', 900, 290)
def _(s):
    k = 560 / 1379.
    for i, (n, c, rl, r, t) in enumerate((('normal', 401.9, 8.1, 968.5, 1379), ('regs', 120.8, 8.6, 968.5, 1098), ('ram', 386.3, 8.3, 9.6, 404.2), ('both', 118.8, 8.1, 9.6, 136.4))):
        y = 24 + i * 54; s.t(110, y + 26, n, 15, a='end', b=True, mono=True); x = 126
        for v, q in ((r, 'o'), (c, 'b'), (rl, 'g')): s.r(x, y, v * k, 38, q, rx=0, lw=1); x += v * k
        s.t(x + 12, y + 25, '%g uW' % t, 15, a='start', b=True)
    for x, q, t in ((126, 'o', 'RAM'), (220, 'b', 'clock'), (320, 'g', 'registers and logic')): s.r(x, 250, 16, 16, q, rx=0); s.t(x + 24, 263, t, 13, a='start')
