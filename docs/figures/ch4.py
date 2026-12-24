from draw import *
S = '04_verification/'

@fig(S + 'gate_delays', 900, 300)
def _(s):
    s.l([(50, 60), (130, 60)], ORANGE, 2.4); s.t(44, 65, 'clk', 14, a='end', mono=True); s.buf(130, 43); s.l([(164, 60), (296, 60)], ORANGE, 2.4, True); s.r(300, 24, 110, 74, 'b', 's1', 16, mono=True); s.l([(410, 60), (520, 60)], BLUE, 2.4, True); s.t(230, 48, 's1_CLK', 13, mono=True); s.t(465, 48, 's1_Q', 13, mono=True)
    s.t(147, 98, 'INTERCONNECT\nand IOPATH', 12, GREY); s.t(355, 118, 'IOPATH CLK to Q', 12, GREY); s.t(560, 50, 'The SDF file has one line for each wire\nand for each way through a cell.', 14, a='start')
    x0 = 120; f = lambda t: x0 + (t + .15) * 480
    for i, (n, t, c) in enumerate((('clk', 0, ORANGE), ('s1_CLK', .275, ORANGE), ('s1_Q', 1.122, BLUE))):
        y = 150 + i * 40; s.t(x0 - 14, y + 18, n, 13.5, a='end', mono=True); a, b = (y, y + 24) if i == 2 else (y + 24, y); s.l([(x0, a), (f(t), a), (f(t) + 4, b), (850, b)], c, 2.4)
    for t in (0, .275, 1.122): s.l([(f(t) + 2, 146), (f(t) + 2, 272)], GREY, 1.2, dash='4 4')
    s.dim(f(0) + 2, f(.275) + 2, 272, '0.275 ns', INK, False); s.dim(f(.275) + 2, f(1.122) + 2, 272, '0.847 ns', INK, False)

@fig(S + 'setup_window', 900, 250)
def _(s):
    x0 = 200; C = 640; k = 1.25
    s.t(x0 - 14, 60, 'D', 14, a='end', mono=True); s.t(x0 - 14, 110, 'CLK', 14, a='end', mono=True); s.t(x0 - 14, 160, 'Q', 14, a='end', mono=True)
    s.r(C - 276 * k, 34, 276 * k, 140, 'r', lw=0, rx=0); s.l([(x0, 42), (C - 212 * k, 42), (C - 212 * k + 6, 66), (850, 66)], BLUE, 2.4); s.l([(x0, 116), (C, 116), (C + 6, 92), (850, 92)], ORANGE, 2.4); s.l([(x0, 166), (C + 60, 166)], GREEN, 2.4); s.bus(C + 60, 850, 144, 'X', k='r')
    s.dim(C - 276 * k, C, 194, 'setup time: 276 ps, D must not change here', RED, False); s.dim(C - 212 * k, C, 80, 'D changed only 212 ps before', INK, False); s.l([(C, 28), (C, 230)], GREY, 1.2, dash='4 4'); s.t(C + 8, 226, '64 ps too late', 14, RED, 'start', True)

@fig(S + 'transistor', 900, 310)
def _(s):
    s.t(200, 30, 'From above, as in KLayout', 15, b=True); s.t(650, 30, 'Cut along the dashed line', 15, b=True)
    s.r(60, 100, 280, 110, 'g', rx=0, fill='#86efac'); s.r(180, 60, 36, 190, 'r', rx=0, fill='#fca5a5'); s.t(198, 268, 'poly: the gate', 13); s.t(78, 92, 'diff: active silicon', 13, GREEN, 'start')
    for x in (100, 270): [s.r(x, y, 22, 22, 'w', rx=0) for y in (118, 168)]
    s.l([(30, 155), (370, 155)], INK, 1.4, dash='6 4'); s.t(120, 230, 'source', 13, GREY); s.t(290, 230, 'drain', 13, GREY)
    s.r(470, 200, 370, 70, 'n', 'silicon', 13, rx=0, fill='#e2e8f0', b=False); s.r(490, 200, 130, 28, 'g', 'source', 12.5, rx=0, b=False); s.r(690, 200, 130, 28, 'g', 'drain', 12.5, rx=0, b=False); s.r(620, 192, 70, 8, 'n', rx=0, fill='#f59e0b', stroke='#b45309'); s.r(620, 150, 70, 42, 'r', 'gate', 13, rx=0)
    for x in (545, 745): s.r(x, 150, 20, 50, 'n', rx=0, fill='#475569'); s.r(x - 25, 126, 70, 24, 'b', 'li1', 12, rx=0, b=False)
    s.dim(620, 690, 118, '0.15 um', INK); s.t(612, 186, 'oxide', 12, '#b45309', 'end'); s.t(655, 296, 'With the right voltage at the gate, current flows below it from source to drain.', 12.5, GREY)

@fig(S + 'nor2_circuit', 900, 360)
def _(s):
    s.l([(150, 34), (330, 34)], RED, 3); s.t(342, 39, 'VPWR', 13, RED, 'start'); s.l([(230, 34), (230, 44)]); s.fet(230, 44, True); s.fet(230, 118, True); s.l([(230, 104), (230, 118)]); s.l([(230, 178), (230, 212)]); s.dot(230, 200)
    s.l([(170, 212), (310, 212)]); s.fet(170, 212); s.fet(310, 212); s.l([(170, 272), (170, 292)]); s.l([(310, 272), (310, 292)]); s.l([(110, 292), (350, 292)], GREY, 3); s.t(362, 297, 'VGND', 13, GREY, 'start'); s.l([(230, 200), (400, 200)]); s.t(412, 205, 'Y', 15, b=True)
    for x, y, n in ((186, 74, 'A'), (186, 148, 'B'), (126, 242, 'A'), (266, 242, 'B')): s.t(x - 8, y + 5, n, 14, a='end', b=True)
    s.t(246, 78, 'two PMOS in series', 13, GREY, 'start'); s.t(246, 114, 'a_109_297#, no contact', 12, PURPLE, 'start', mono=True); s.t(230, 330, 'two NMOS in parallel', 13, GREY)
    s.t(520, 60, 'Read it like this', 15, a='start', b=True); s.t(520, 90, 'Y is 1 only if both PMOS conduct:\nA = 0 and B = 0.\n\nY is 0 if one NMOS conducts:\nA = 1 or B = 1.', 14, a='start')
    for i, r in enumerate((('A', 'B', 'Y'), ('0', '0', '1'), ('0', '1', '0'), ('1', '0', '0'), ('1', '1', '0'))):
        for j, v in enumerate(r): s.r(520 + j * 52, 212 + i * 26, 52, 26, 'n' if i == 0 else ('g' if (i == 1 and j == 2) else 'w'), v, 13, rx=0, b=i == 0, mono=True)

@fig(S + 'drc_rules', 900, 290)
def _(s):
    T = ('Width', 'Distance', 'Metal around a via', 'Area', 'N-well distance')
    for i, t in enumerate(T):
        x = 12 + i * 177; s.t(x + 84, 30, t, 14.5, b=True); i and s.l([(x - 4, 16), (x - 4, 274)], LINE, .8)
    m = '#93c5fd'
    s.r(70, 60, 44, 130, 'b', rx=0, fill=m); s.dim(70, 114, 208, 'met2: 0.14', INK, False); s.t(96, 254, 'too thin: it breaks', 12.5, RED)
    for x in (215, 295): s.r(x, 60, 40, 130, 'b', rx=0, fill=m)
    s.dim(255, 295, 208, 'met3: 0.30', INK, False); s.t(273, 254, 'too close: they touch', 12.5, RED)
    s.r(395, 80, 110, 90, 'b', rx=0, fill=m); s.r(424, 99, 52, 52, 'n', rx=0, fill='#475569'); s.t(450, 130, 'via', 13, '#ffffff'); s.dim(395, 424, 190, '0.085', INK, False); s.vdim(518, 151, 170, '', INK); s.t(523, 140, '0.04', 12, GREY, 'middle'); s.t(450, 254, 'no margin: it misses', 12.5, RED)
    s.r(590, 100, 70, 24, 'b', rx=0, fill=m); s.t(625, 150, 'met2: 0.0676 um²', 13, GREY); s.t(627, 254, 'too small: it falls off', 12.5, RED)
    s.r(728, 60, 56, 130, 'p', 'n-well', 11.5, rx=0, b=False); s.r(828, 60, 56, 130, 'p', 'n-well', 11.5, rx=0, b=False); s.dim(784, 828, 208, '1.27', INK, False); s.t(804, 254, 'too close: current flows', 12.5, RED); s.t(888, 282, 'all lengths in um', 11.5, GREY, 'end')

@fig(S + 'lvs_flow', 900, 260)
def _(s):
    s.r(20, 30, 170, 64, 'p', 'Layout (.gds)', sub='shapes'); s.r(20, 160, 170, 64, 'b', 'Netlist (.v)', sub='from Innovus'); s.r(270, 30, 190, 64, 'o', 'Magic', sub='finds transistors and nets'); s.r(540, 30, 130, 64, 'n', 'Circuit', sub='.spice'); s.r(540, 160, 130, 64, 'n', 'Circuit', sub='with power pins')
    s.r(740, 90, 140, 74, 'g', 'Netgen', sub='the same circuit?')
    for a in (((190, 62), (266, 62)), ((460, 62), (536, 62)), ((190, 192), (536, 192)), ((670, 62), (810, 62), (810, 86)), ((670, 192), (810, 192), (810, 168))): s.l(list(a), INK, 2.2, True)
    s.t(365, 116, 'poly over silicon = transistor\nshapes that touch = one net', 12.5, GREY)

@fig(S + 'lvs_mismatch', 900, 330)
def _(s):
    T = (('Open', 'one net more', 'in the layout'), ('Short', 'one net fewer', 'in the layout'), ('Swapped wires', 'the same number', 'wrong partners'), ('Wrong cell', 'the same number', 'another type'))
    for i, (t, a, b) in enumerate(T):
        x = 14 + i * 222; s.t(x + 100, 30, t, 15.5, b=True); i and s.l([(x - 8, 16), (x - 8, 314)], LINE, .8); s.t(x + 100, 288, a, 14, RED, b=True); s.t(x + 100, 308, b, 13, GREY)
        for y, n in ((58, 'netlist'), (168, 'layout')):
            s.t(x, y, n, 12.5, GREY, 'start'); lay = n == 'layout'; k = 'r' if (lay and i == 3) else 'g'
            for yy in (y + 10, y + 52): s.r(x + 10, yy, 50, 30, 'o', 'RAM' if i != 3 else 'reg', 12, b=False); s.r(x + 140, yy, 50, 30, k, ('or2' if i != 3 else ('nor2' if lay else 'nand2')) if yy == y + 10 or i != 3 else 'inv', 12, b=False) if not (i == 3 and yy != y + 10) else s.r(x + 140, yy, 50, 30, 'g', 'inv', 12, b=False)
            A, B = y + 25, y + 67; c = RED if lay else INK
            if lay and i == 0: s.l([(x + 60, A), (x + 88, A)], RED, 2.4); s.l([(x + 112, A), (x + 140, A)], RED, 2.4); s.l([(x + 60, B), (x + 140, B)])
            elif lay and i == 1: s.l([(x + 60, A), (x + 140, A)]); s.l([(x + 60, B), (x + 140, B)]); s.l([(x + 100, A), (x + 100, B)], RED, 4)
            elif lay and i == 2: s.l([(x + 60, A), (x + 84, A), (x + 116, B), (x + 140, B)], RED, 2.4); s.l([(x + 60, B), (x + 84, B), (x + 116, A), (x + 140, A)], RED, 2.4)
            else: s.l([(x + 60, A), (x + 140, A)]); s.l([(x + 60, B), (x + 140, B)])
