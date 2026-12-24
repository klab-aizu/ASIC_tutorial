from draw import *
S = '02_synthesis/'

@fig(S + 'inputs_outputs', 900, 300)
def _(s):
    for i, (k, a, b) in enumerate((('b', 'Verilog', 'what to build'), ('o', 'Library (.lib)', 'function, delay, area, power'), ('g', 'Outlines (.lef)', 'size of the cells'), ('p', 'Constraints (.sdc)', 'how fast, and what is outside'))):
        y = 20 + i * 66; s.r(30, y, 230, 52, k, a, sub=b); s.l([(260, y + 26), (310, y + 26), (310, 145), (356, 145)], INK, 1.8, i == 0)
    s.r(360, 100, 160, 90, 'y', 'Genus', 18, sub='synthesis'); s.l([(520, 145), (576, 145)], INK, 2.4, True)
    s.r(580, 60, 290, 80, 'b', 'Netlist (.v)', sub='only library cells, and the wires\nbetween them'); s.r(580, 160, 290, 64, 'n', 'Reports', sub='timing, area, warnings')

@fig(S + 'setup_hold', 900, 430)
def _(s):
    s.ff(150, 40, 'first flip-flop'); s.ff(640, 40, 'second flip-flop'); s.cloud(340, 44, 170, 46, 'gates'); s.l([(214, 61), (336, 61)], BLUE, 2.4, True); s.l([(510, 61), (636, 61)], BLUE, 2.4, True)
    s.l([(60, 138), (620, 138), (620, 98), (640, 98)], ORANGE, 2); s.l([(130, 138), (130, 98), (150, 98)], ORANGE, 2); s.t(52, 143, 'clk', 14, a='end', mono=True)
    x, y = 110, 190; s.t(x - 14, y + 20, 'clk', 14, a='end', mono=True); s.wave(x, y, '0011110000111100', 45, 30, ORANGE); L, C = x + 90, x + 450
    s.t(x - 14, y + 90, 'D of the', 13, a='end'); s.t(x - 14, y + 107, 'second', 13, a='end'); Y = y + 74; A, Q = L + 205, C - 50
    s.r(Q, Y - 8, 50, 46, 'r', lw=0, rx=0); s.r(C, Y - 8, 26, 46, 'o', lw=0, rx=0)
    s.bus(x, A, Y, 'old data', k='n', h=30); s.bus(A, x + 720, Y, 'new data', k='b', h=30)
    for px in (L, C): s.l([(px, y - 14), (px, 398)], GREY, 1.4, dash='5 4')
    s.t(L, y - 20, 'launch', 14, b=True); s.t(C, y - 20, 'capture', 14, b=True)
    s.dim(L, C, 398, 'one period', INK, False); s.dim(L, A, 334, 'path delay', BLUE, False); s.dim(A, Q, 334, 'slack', GREEN, False); s.t(Q + 25, 324, 'setup', 12.5, RED); s.t(C + 6, 324, 'hold', 12.5, ORANGE, 'start')
    s.t(C + 50, 352, 'D must not change in the\nred and orange windows.', 13, GREY, 'start')

@fig(S + 'io_delay', 900, 270)
def _(s):
    s.r(250, 40, 400, 150, 'n', fill='#f8fafc', rx=10); s.t(450, 62, 'our chip', 15, b=True)
    for x, a in ((40, 'sends'), (690, 'receives')): s.r(x, 75, 170, 90, 'y', 'Other chip', sub=a + ' the data')
    s.r(330, 88, 90, 60, 'b', 'flip-\nflop', 14); s.r(480, 88, 90, 60, 'b', 'flip-\nflop', 14)
    s.l([(210, 118), (326, 118)], BLUE, 2.4, True); s.l([(570, 118), (686, 118)], BLUE, 2.4, True); s.dot(250, 118); s.dot(650, 118); s.t(246, 82, 'rxd', 13, a='end', mono=True); s.t(654, 82, 'txd', 13, a='start', mono=True)
    s.dim(60, 250, 214, 'set_input_delay 4.0', ORANGE, False); s.dim(250, 330, 214, 'ours', BLUE, False); s.dim(570, 650, 214, 'ours', BLUE, False); s.dim(650, 840, 214, 'set_output_delay 4.0', ORANGE, False)
    s.t(450, 258, 'Both parts together must fit into one period.', 13.5, GREY)

@fig(S + 'synchronizer', 900, 290)
def _(s):
    s.ff(170, 40, 's1', 'r'); s.ff(330, 40, 's2', 'g'); s.l([(60, 61), (166, 61)], BLUE, 2.4, True); s.t(56, 66, 'rxd', 14, a='end', mono=True); s.l([(234, 61), (326, 61)], RED, 2.4, True); s.l([(394, 61), (480, 61)], GREEN, 2.4, True); s.t(488, 66, 'safe to use', 14, GREEN, 'start')
    s.l([(60, 140), (310, 140), (310, 98), (330, 98)], ORANGE, 2); s.l([(150, 140), (150, 98), (170, 98)], ORANGE, 2); s.t(52, 145, 'clk', 14, a='end', mono=True)
    s.t(620, 60, 's1 can be hit at a bad moment.\nIt has one full cycle to settle\nbefore s2 looks at it.', 14, a='start')
    x = 110
    for n, y in (('clk', 172), ('rxd', 212), ('s1', 252)): s.t(x - 16, y + 17, n, 13.5, a='end', mono=True)
    s.wave(x, 172, '0110011001100110', 44, 22, ORANGE); s.l([(x, 234), (x + 215, 234), (x + 225, 212), (x + 704, 212)], BLUE, 2.2)
    s.l([(x, 274), (x + 222, 274)], RED, 2.2); s.path('M%g,274 q12,-12 24,-10 t22,2 t22,-6 t18,-8' % (x + 222), RED, 2.2); s.l([(x + 308, 252), (x + 704, 252)], RED, 2.2)
    s.l([(x + 220, 165), (x + 220, 280)], GREY, 1.2, dash='4 4'); s.l([(x + 396, 165), (x + 396, 280)], GREY, 1.2, dash='4 4'); s.t(x + 330, 246 - 6 + 30, 'settled', 12, GREY, 'start'); s.t(x + 404, 246, 's2 reads a clear value here', 12.5, GREY, 'start')

@fig(S + 'stages', 900, 290)
def _(s):
    for i, (k, a, b, n) in enumerate((('b', 'elaborate', 'Verilog becomes flip-flops\nand operations', '568'), ('p', 'syn_generic', 'the same logic,\nwithout duplicates', '526'), ('g', 'syn_map', 'real cells from\nthe library', '450'), ('o', 'syn_opt', 'other sizes,\nfewer cells', '448'))):
        x = 20 + i * 222; s.r(x, 24, 194, 170, k, rx=10); s.t(x + 97, 48, a, 15, b=True, mono=True); s.t(x + 97, 222, b, 13, GREY); s.t(x + 97, 272, n + ' instances', 14, b=True)
        if i < 3: s.l([(x + 196, 108), (x + 218, 108)], INK, 2.4, True)
    x = 20; s.r(x + 20, 74, 60, 36, 'w', '==', 16); s.r(x + 20, 134, 60, 36, 'w', '+ 1', 16); s.mux(x + 105, 84, h=78, k='w'); s.r(x + 152, 100, 30, 42, 'w', 'FF', 12)
    s.l([(x + 80, 92), (x + 92, 92), (x + 92, 108), (x + 105, 108)]); s.l([(x + 80, 152), (x + 92, 152), (x + 92, 138), (x + 105, 138)]); s.l([(x + 135, 122), (x + 152, 122)])
    x = 242; s.and2(x + 25, 76, k='w'); s.or2(x + 25, 134, k='w'); s.and2(x + 92, 104, k='w'); s.r(x + 154, 104, 30, 42, 'w', 'FF', 12); s.l([(x + 71, 96), (x + 82, 96), (x + 82, 114), (x + 92, 114)]); s.l([(x + 73, 154), (x + 82, 154), (x + 82, 134), (x + 92, 134)]); s.l([(x + 138, 124), (x + 154, 124)])
    for j, nn in ((2, ('nand2_1', 'nor2_1', 'or2_0')), (3, ('nand2_1', 'nor2_2', 'or2_0'))):
        x = 20 + j * 222; s.and2(x + 22, 72, k='w', inv=True); s.t(x + 45, 126, nn[0], 11.5, mono=True); s.or2(x + 22, 134, k='w', inv=True, w=48 if j == 2 else 56, h=40 if j == 2 else 46); s.t(x + 48, 192 - (4 if j == 2 else 2), nn[1], 11.5, RED if j == 3 else INK, mono=True)
        s.or2(x + 98, 98, k='w'); s.t(x + 118, 152, nn[2], 11.5, mono=True); s.r(x + 156, 97, 32, 42, 'w', 'dfr', 11); s.l([(x + 78, 92), (x + 90, 92), (x + 90, 108), (x + 104, 108)]); s.l([(x + 82 + (0 if j == 2 else 8), 156), (x + 92, 156), (x + 92, 128), (x + 104, 128)]); s.l([(x + 146, 118), (x + 156, 118)])

@fig(S + 'path_timeline', 900, 330)
def _(s):
    x0, w = 60, 780; f = lambda t: x0 + w * t / 20000.
    s.t(20, 30, 'The whole cycle', 15, a='start', b=True); s.wave(x0, 46, '10', w / 2, 28, ORANGE); s.l([(x0 + w, 74), (x0 + w, 46)], ORANGE, 2.2)
    s.r(f(10000), 92, f(11596) - f(10000), 30, 'b', rx=0); s.r(f(11596), 92, f(19452) - f(11596), 30, 'g', 'slack 7856', 14, rx=0); s.r(f(19452), 92, f(20000) - f(19452), 30, 'r', rx=0)
    for t, n in ((0, '0'), (20000, '20000 ps')): s.l([(f(t), 40), (f(t), 128)], GREY, 1.2, dash='4 4'); s.t(f(t), 144, n, 12.5, GREY)
    s.l([(f(10000), 40), (f(10000), 128)], GREY, 1.2, dash='4 4'); s.t(f(10000) - 12, 96, '10000: falling edge,\nthe RAM starts', 12.5, GREY, 'end'); s.t(f(18600), 144, 'setup 298 and\nuncertainty 250', 12.5, RED, 'end')
    s.l([(f(10000), 122), (100, 218)], BLUE, 1, dash='4 3'); s.l([(f(11596), 122), (840, 218)], BLUE, 1, dash='4 3'); s.t(20, 206, 'The path', 15, a='start', b=True)
    x = 100.; k = 740 / 1596.
    for d, n, c in ((344, 'RAM', 'o'), (453, 'or2_0', 'b'), (435, 'a22o_1', 'b'), (227, 'mux2i_1', 'b'), (137, 'nor2_1', 'b')): s.r(x, 220, d * k, 50, c, str(d), 15, rx=0); s.t(x + d * k / 2, 290, n, 13, mono=True); x += d * k
    s.t(470, 318, '344 + 453 + 435 + 227 + 137 = 1596 ps', 14, GREY)

@fig(S + 'interpolate', 900, 320)
def _(s):
    X0, X1, Y0, Y1 = 330, 700, 80, 250; xp, yp = X0 + .81 * (X1 - X0), Y0 + .16 * (Y1 - Y0)
    s.l([(X0, Y0), (X1, Y0)], LINE); s.l([(X0, Y1), (X1, Y1)], LINE); s.l([(X0, Y0), (X0, Y1)], LINE); s.l([(X1, Y0), (X1, Y1)], LINE)
    for x, y, v, a in ((X0, Y0, '0.1119', 'end'), (X1, Y0, '0.1373', 'start'), (X0, Y1, '0.1944', 'end'), (X1, Y1, '0.2435', 'start')): s.dot(x, y, BLUE, 7); s.t(x + (14 if a == 'start' else -14), y - 8, v, 15, BLUE, a, True)
    s.l([(xp, Y0), (xp, Y1)], ORANGE, 2, dash='5 4'); s.dot(xp, Y0, ORANGE, 6); s.dot(xp, Y1, ORANGE, 6); s.t(xp - 10, Y0 - 12, '0.1325', 15, ORANGE, 'end', True); s.t(xp - 10, Y1 - 12, '0.2342', 15, ORANGE, 'end', True)
    s.c(xp, yp, 8, fill=RED, stroke=RED); s.t(xp - 16, yp + 14, 'our gate: 0.1374 ns', 16, RED, 'end', True)
    s.t(X0, Y1 + 28, 'load 0.00133 pF', 13, GREY); s.t(X1, Y1 + 28, '0.00353 pF', 13, GREY); s.t(xp, Y1 + 28, '0.0031', 13, ORANGE); s.t(20, Y0 + 5, 'input transition 0.2236 ns', 13, GREY, 'start'); s.t(20, Y1 + 5, '0.6300 ns', 13, GREY, 'start')
    s.num(X0 + 90, Y0 - 32, 1); s.t(X0 + 108, Y0 - 27, 'along each row', 13, a='start'); s.num(20 + 12, 305, 2); s.t(52, 310, 'then down between the two orange points, 0.048 of the way (drawn larger here)', 13, a='start')

@fig(S + 'area_speed', 900, 330)
def _(s):
    X = lambda i: 130 + i * 150; Y = lambda a: 270 - a / 8500. * 220
    for a in (0, 2000, 4000, 6000, 8000): s.l([(90, Y(a)), (780, Y(a))], '#94a3b8', .7, dash='3 4'); s.t(82, Y(a) + 5, a, 13, GREY, 'end')
    for i, (p, ar, sl, ok) in enumerate((('20 ns', 6028, '7.856', 1), ('6 ns', 6052, '0.490', 1), ('4 ns', 5837, '0.002', 1), ('3 ns', 6352, '0.003', 1), ('2.5 ns', 8092, '-0.244', 0))):
        s.r(X(i) - 40, Y(ar), 80, 270 - Y(ar), 'g' if ok else 'r', rx=3); s.t(X(i), Y(ar) - 10, ar, 14, b=True); s.t(X(i), 292, p, 15, b=True); s.t(X(i), 313, 'slack %s' % sl, 13, GREEN if ok else RED)
    s.t(24, 150, 'cell area, um² (without the RAM)', 13, GREY, rot=-90)

@fig(S + 'pipeline', 900, 330)
def _(s):
    s.t(24, 32, 'Before', 15, a='start', b=True); s.ff(80, 50); s.r(230, 48, 440, 60, 'r', 'slow logic', rx=30); s.ff(760, 50); s.l([(144, 71), (226, 71)], BLUE, 2.4, True); s.l([(670, 71), (756, 71)], BLUE, 2.4, True); s.dim(144, 760, 146, 'everything has to fit into one period', RED, False)
    s.t(24, 200, 'After', 15, a='start', b=True); s.ff(80, 215); s.r(200, 213, 180, 60, 'g', 'first half', rx=30); s.ff(420, 215, '', 'o'); s.r(540, 213, 180, 60, 'g', 'second half', rx=30); s.ff(760, 215)
    for a, b in ((144, 196), (380, 416), (484, 536), (720, 756)): s.l([(a, 236), (b, 236)], BLUE, 2.4, True)
    s.dim(144, 420, 304, 'one period', GREEN, False); s.dim(484, 760, 304, 'one period', GREEN, False); s.t(452, 208, 'new', 13, ORANGE, b=True)

@fig(S + 'mistakes', 900, 300)
def _(s):
    for i, t in enumerate(('1. A latch', '2. Two drivers', '3. Nobody drives it')): s.t(150 + i * 300, 34, t, 16, b=True)
    s.l([(300, 20), (300, 280)], LINE, 1); s.l([(600, 20), (600, 280)], LINE, 1)
    s.mux(70, 70, w=34, h=130)
    for j, n in enumerate(('a', 'b', 'c', '?')): s.l([(44, 92 + j * 28), (70, 92 + j * 28)], RED if n == '?' else INK, 2); s.t(38, 97 + j * 28, n, 14, RED if n == '?' else INK, 'end', n == '?')
    s.l([(87, 218), (87, 194)]); s.t(87, 236, 'sel', 13, mono=True); s.r(150, 100, 80, 70, 'r', 'latch', 15); s.l([(104, 135), (146, 135)], INK, 2, True); s.l([(230, 135), (262, 135)]); s.t(272, 140, 'y', 14); s.t(150, 272, 'sel = 3 has no value, so y must be stored', 12.5, GREY)
    s.buf(370, 70, k='g'); s.buf(370, 160, k='g'); s.t(360, 92, 'a = 1', 13, a='end'); s.t(360, 182, 'b = 0', 13, a='end'); s.l([(404, 87), (470, 87), (470, 177), (404, 177)], RED, 3); s.l([(470, 132), (530, 132)], RED, 3); s.t(542, 137, 'z', 14); s.t(478, 100, 'up', 13, RED, 'start'); s.t(478, 172, 'down', 13, RED, 'start'); s.t(450, 236, 'the simulation shows X,', 12.5, GREY); s.t(450, 256, 'a real chip gets hot', 12.5, GREY)
    s.and2(720, 110, 56, 50); s.l([(660, 124), (720, 124)], RED, 2, dash='5 4'); s.l([(660, 146), (720, 146)]); s.l([(776, 135), (830, 135)]); s.t(650, 128, 'unused', 13, RED, 'end', mono=True); s.t(650, 150, 'a', 13, a='end', mono=True); s.t(842, 140, 'w', 14); s.c(664, 124, 5, 'r'); s.t(750, 236, 'often a typing error', 12.5, GREY); s.t(750, 256, 'in the name of a wire', 12.5, GREY)
