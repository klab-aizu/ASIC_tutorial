from draw import *
S0, S1 = '00_setup/', '01_rtl_simulation/'

@fig(S0 + 'flow', 900, 560)
def _(s):
    s.r(30, 30, 200, 56, 'b', 'Verilog (RTL)', sub='you write this')
    s.r(30, 170, 200, 56, 'g', 'Netlist (.v)', sub='gates and connections')
    s.r(30, 310, 200, 90, 'o', 'Layout (.gds)', sub='and netlist (.v),\nwires (.spef), delays (.sdf)')
    s.r(30, 480, 200, 50, 'p', 'Ready for the factory')
    for y1, y2, n, tool, ch in ((86, 166, 'Synthesis', 'Genus', '2'), (226, 306, 'Place and route', 'Innovus', '3')):
        s.l([(130, y1), (130, y2)], INK, 2.5, True); s.t(145, y1 + 34, n, 15, a='start', b=True); s.t(145, y1 + 54, '%s, chapter %s' % (tool, ch), 13, GREY, 'start')
    s.l([(130, 400), (130, 476)], INK, 2.5, True); s.t(145, 444, 'all checks passed', 13, GREY, 'start')
    s.r(400, 30, 220, 56, 'n', 'RTL simulation', sub='ModelSim, chapter 1'); s.l([(230, 58), (396, 58)], BLUE, 2, True)
    s.t(645, 54, 'Does it do\nthe right thing?', 14, INK, 'start')
    rows = ((190, 'Gate-level simulation', 'ModelSim, chapter 4', 'Does it still work\nwith real delays?'),
            (262, 'DRC', 'Magic, chapter 4', 'Can the factory\nmake these shapes?'),
            (334, 'LVS', 'Magic and Netgen, chapter 4', 'Do the shapes form\nthe right circuit?'),
            (406, 'Timing', 'PrimeTime, chapter 5', 'Is it fast enough,\nin every corner?'),
            (478, 'Power', 'PrimeTime, chapter 5', 'How much does it use?'))
    s.l([(230, 355), (330, 355)], ORANGE, 2); s.l([(330, 218), (330, 506)], ORANGE, 2)
    for y, a, b, q in rows:
        s.r(400, y, 220, 56, 'n', a, sub=b); s.l([(330, y + 28), (396, y + 28)], ORANGE, 2, True); s.t(645, y + 24, q, 14, a='start')
    s.t(400, 140, 'Checks. If one fails, you go back.', 14, GREY, 'start')

@fig(S0 + 'environment', 900, 270)
def _(s):
    s.r(30, 90, 150, 80, 'n', 'New terminal', sub='knows only Linux')
    s.r(260, 90, 170, 80, 'b', 'env.sh', sub='same for everybody', mono=True); s.r(260, 200, 170, 54, 'y', 'site.sh', sub='your lab only', mono=True)
    s.l([(345, 200), (345, 174)], INK, 2, True); s.l([(180, 130), (256, 130)], INK, 2, True); s.t(218, 118, 'source', 13, GREY, mono=True)
    for y, k, a, b in ((25, 'g', 'PATH', 'folders with the programs'), (105, 'o', 'CDS_LIC_FILE, ...', 'address of the licence server'), (185, 'p', 'TUT_ROOT, PDK, SC, ...', 'folders with our files')):
        s.l([(430, 130), (470, 130), (470, y + 28), (506, y + 28)], INK, 2, True); s.r(510, y, 180, 56, k, a, 13, sub=None, mono=True); s.t(705, y + 33, b, 13.5, GREY, 'start')

@fig(S0 + 'pdk_files', 900, 330)
def _(s):
    s.t(110, 32, 'One cell', 15, b=True); s.t(365, 32, 'Files in libs.ref', 15, b=True); s.t(730, 32, 'Tools', 15, b=True)
    s.r(40, 130, 140, 80, 'b', 'inv_1', 17, mono=True)
    rows = (('verilog', 'what it does', 'b'), ('lib', 'delay, power, size', 'o'), ('lef, techlef', 'outline, pins, metal rules', 'g'), ('gds', 'all shapes', 'p'), ('spice', 'its transistors', 'y'))
    for i, (a, b, k) in enumerate(rows):
        y = 48 + i * 54; s.l([(180, 170), (215, 170), (215, y + 22), (246, y + 22)], LINE, 1.6, True); s.r(250, y, 230, 44, k, a, 14, sub=b, mono=True)
    tools = (('ModelSim', 48), ('Genus', 102), ('PrimeTime', 156), ('Innovus', 210), ('Magic, Netgen', 264))
    for n, y in tools: s.r(650, y, 160, 44, 'n', n, 15)
    for a, b, c in ((0, 0, BLUE), (1, 1, ORANGE), (1, 2, ORANGE), (1, 3, ORANGE), (2, 3, GREEN), (2, 1, GREEN), (3, 4, PURPLE), (4, 4, INK)):
        s.l([(480, 70 + a * 54), (646, 70 + b * 54)], c, 1.8, True)

@fig(S0 + 'corners', 900, 320)
def _(s):
    s.l([(90, 270), (560, 270)], INK, 2, True); s.l([(90, 270), (90, 30)], INK, 2, True)
    s.t(330, 303, 'temperature', 14); s.t(40, 150, 'voltage', 14, rot=-90)
    for x, l in ((150, '-40 °C'), (290, '25 °C'), (470, '100 °C')): s.l([(x, 266), (x, 274)]); s.t(x, 289, l, 12, GREY)
    for y, l in ((60, '1.95 V'), (130, '1.80 V'), (220, '1.60 V')): s.l([(86, y), (94, y)]); s.t(78, y + 4, l, 12, GREY, 'end')
    for x, y, k, n in ((150, 60, 'g', 'ff_n40C_1v95'), (290, 130, 'b', 'tt_025C_1v80'), (470, 220, 'r', 'ss_100C_1v60')):
        s.c(x, y, 11, k, fill=PAIR[k][1]); s.t(x + 20, y + 5, n, 14, a='start', mono=True)
    s.l([(175, 80), (450, 208)], LINE, 2, True, '6 5'); s.t(345, 98, 'every cell gets slower', 13, GREY, 'start')
    for y, k, a, b in ((50, 'g', 'fast', 'Data can arrive too early.\nHere we check hold.'), (140, 'b', 'typical', 'A chip on your desk.\nHere we calculate power.'), (230, 'r', 'slow', 'Data can arrive too late.\nHere we check setup.')):
        s.r(600, y - 22, 80, 40, k, a, 14); s.t(692, y - 7, b, 12.5, a='start')

@fig(S0 + 'inverter', 900, 300)
def _(s):
    s.t(150, 30, 'Circuit', 15, b=True); s.t(570, 30, 'What the delay table measures', 15, b=True)
    s.l([(110, 55), (210, 55)], RED, 3); s.t(222, 60, 'VPWR', 13, RED, 'start'); s.l([(170, 55), (170, 75)]); s.fet(170, 75, True); s.fet(170, 165)
    s.l([(170, 135), (170, 165)]); s.l([(170, 225), (170, 245)]); s.l([(110, 245), (210, 245)], GREY, 3); s.t(222, 250, 'VGND', 13, GREY, 'start')
    s.l([(126, 105), (90, 105), (90, 195), (126, 195)]); s.l([(60, 150), (90, 150)]); s.t(50, 155, 'A', 15, b=True); s.l([(170, 150), (230, 150)]); s.dot(170, 150); s.t(242, 155, 'Y', 15, b=True)
    s.t(182, 110, 'PMOS, 1.00 um', 12, GREY, 'start'); s.t(182, 200, 'NMOS, 0.65 um', 12, GREY, 'start')
    x = 400
    for y, n in ((60, 'A'), (165, 'Y')): s.t(x - 14, y + 35, n, 15, b=True); s.l([(x, y + 30), (840, y + 30)], LINE, 1, dash='4 4'); s.t(846, y + 34, '50%', 12, GREY, 'start')
    s.l([(x, 60), (x + 90, 60), (x + 150, 120), (840, 120)], BLUE, 2.5); s.l([(x, 225), (x + 170, 225), (x + 310, 165), (840, 165)], ORANGE, 2.5)
    s.l([(x + 120, 90), (x + 120, 262)], GREY, 1, dash='3 3'); s.l([(x + 240, 195), (x + 240, 262)], GREY, 1, dash='3 3')
    s.dim(x + 120, x + 240, 262, 'delay (cell_rise)', INK, False); s.t(x + 160, 82, 'input transition: how slow this edge is', 12.5, GREY, 'start')
    s.t(x + 262, 225, 'a larger load makes this edge flatter', 12.5, GREY, 'start')

@fig(S1 + 'block_diagram', 900, 250)
def _(s):
    s.r(150, 20, 720, 210, 'n', rx=12, fill='#f8fafc'); s.t(166, 44, 'uart_sram', 15, a='start', b=True, mono=True)
    s.r(20, 90, 80, 90, 'w', 'PC', 16); s.r(200, 62, 130, 56, 'b', 'uart_rx', mono=True); s.r(200, 150, 130, 56, 'b', 'uart_tx', mono=True)
    s.r(440, 62, 140, 144, 'g', 'mem_ctrl', mono=True, sub='decodes\nthe commands'); s.r(710, 62, 140, 144, 'o', 'SRAM', sub='256 words\nof 32 bits')
    s.l([(100, 110), (128, 110), (128, 90), (196, 90)], BLUE, 2, True); s.t(156, 82, 'rxd', 14, mono=True, a='start'); s.l([(200, 178), (128, 178), (128, 160), (104, 160)], BLUE, 2, True); s.t(156, 170, 'txd', 14, mono=True, a='start')
    for y, r in ((90, 1), (178, 0)):
        p = [(330, y), (436, y)] if r else [(440, y), (334, y)]; s.l(p, BLUE, 4, True); s.t(385, y - 10, 'bytes', 13, GREY)
        p = [(580, y), (706, y)] if r else [(710, y), (584, y)]; s.l(p, ORANGE, 4, True)
    s.t(645, 80, '32 bits', 13, GREY); s.t(645, 168, '32 bits', 13, GREY)

@fig(S1 + 'protocol', 900, 300)
def _(s):
    def row(y, t, items, k):
        s.t(24, y + 22, t, 14, a='start'); 
        for i, v in items: s.r(130 + i * 78, y, 74, 34, k, v, 14, mono=True, rx=4)
    s.t(24, 32, 'Write DEADBEEF to address 00', 15, a='start', b=True)
    row(48, 'PC sends', [(0, 'W 57'), (1, '00'), (2, 'EF'), (3, 'BE'), (4, 'AD'), (5, 'DE')], 'b'); row(92, 'chip sends', [(6, 'K 4B')], 'g')
    s.t(247, 150, 'address', 12.5, GREY); s.t(442, 150, 'data, lowest byte first', 12.5, GREY); s.t(637, 150, 'done', 12.5, GREY)
    s.l([(290, 134), (590, 134)], LINE, 1.5); s.l([(210, 134), (282, 134)], LINE, 1.5)
    s.t(24, 192, 'Read address 00', 15, a='start', b=True)
    row(208, 'PC sends', [(0, 'R 52'), (1, '00')], 'b'); row(252, 'chip sends', [(2, 'EF'), (3, 'BE'), (4, 'AD'), (5, 'DE')], 'g')
    s.l([(700, 270), (860, 270)], GREY, 1.5, True); s.t(780, 292, 'time', 13, GREY)

@fig(S1 + 'uart_byte', 900, 250)
def _(s):
    x, st, y = 90, 66, 70; bits = '1' + '0' + '11101010' + '1' + '1'
    s.t(50, y + 20, 'rxd', 15, mono=True, b=True)
    s.r(x + st, y - 14, st, 62, 'o', lw=0, rx=0); s.r(x + 10 * st, y - 14, st, 62, 'g', lw=0, rx=0)
    s.wave(x, y, bits, st, 34)
    names = ['rest', 'start'] + ['bit %d' % i for i in range(8)] + ['stop', 'rest']
    for i, n in enumerate(names):
        s.t(x + i * st + st / 2, 42, n, 12.5, INK if 1 <= i <= 10 else GREY); s.t(x + i * st + st / 2, 136, bits[i], 17, b=1 < i < 10, c=BLUE if 1 < i < 10 else GREY, mono=True)
    for i in range(1, 11): s.dot(x + i * st + st / 2, y if bits[i] == '1' else y + 34, RED, 4.5)
    s.dim(x + 3 * st, x + 4 * st, 168, '434 clock cycles', INK, False); s.dot(x + 6 * st, 164, RED, 4.5); s.t(x + 6 * st + 12, 169, 'the receiver looks at the line in the middle of each bit', 13, a='start')
    s.t(x + st * 2, 224, 'bit 7 to bit 0:  0101 0111  =  57 hex  =  W', 15, a='start', mono=True)

@fig(S1 + 'ram_timing', 900, 330)
def _(s):
    x, st = 150, 70; rows = (('clk', 40), ('state', 90), ('ram_csb', 140), ('ram_addr', 190), ('ram_dout', 240))
    for n, y in rows: s.t(x - 14, y + 18, n, 14, a='end', mono=True)
    s.wave(x, 40, '1010101010', st, 26, INK)
    for a, b, n in ((0, 2, 'ACCESS'), (2, 4, 'WAIT'), (4, 6, 'CAPTURE'), (6, 10, 'SEND')): s.bus(x + a * st, x + b * st, 90, n, k='g')
    s.wave(x, 140, '1100111111', st, 26, ORANGE); s.bus(x, x + 10 * st, 190, 'address'); s.l([(x, 253), (x + 5 * st + 22, 253)], RED, 2.2); s.t(x + 180, 247, 'x (unknown)', 12.5, RED); s.bus(x + 5 * st + 22, x + 6 * st + 8, 240, 'data', k='b'); s.l([(x + 6 * st + 8, 253), (x + 10 * st, 253)], RED, 2.2)
    for i, (px, n, t) in enumerate(((2, '1', 'csb goes low'), (4, '2', 'RAM takes the address'), (5, '3', 'RAM starts to read'), (6, '4', 'controller stores the data'))):
        s.l([(x + px * st, 30), (x + px * st, 282)], RED if i == 3 else LINE, 1.4, dash='4 4'); s.num(x + px * st, 20, n)
    for i, (n, t) in enumerate((('1', 'csb goes low'), ('2', 'RAM takes the address'), ('3', 'falling edge: RAM reads'), ('4', 'controller stores data'))):
        px = 30 + i * 220 - (30 if i == 1 else 0); s.num(px + 10, 306, n); s.t(px + 28, 311, t, 13.5, a='start')

@fig(S1 + 'sim_steps', 900, 210)
def _(s):
    s.r(20, 70, 140, 64, 'b', 'Verilog files', sub='design, testbench'); s.r(250, 70, 150, 64, 'y', 'Library', sub='folder work'); s.r(500, 70, 160, 64, 'g', 'Loaded design', sub='all modules joined'); s.r(740, 70, 140, 64, 'o', 'Waveforms', sub='and messages')
    for a, b, n, e in ((160, 246, 'vlog', 'finds typing errors'), (400, 496, 'vsim', 'finds missing modules\nand wrong ports'), (660, 736, 'run', 'time moves on')):
        s.l([(a, 102), (b, 102)], INK, 2.4, True); s.t((a + b) / 2 - 2, 90, n, 15, b=True, mono=True); s.t((a + b) / 2, 164, e, 13, GREY)
    s.t(325, 52, 'made by vlib', 13, GREY)

@fig(S1 + 'events', 900, 260)
def _(s):
    s.r(30, 60, 210, 150, 'n', rx=8); s.t(135, 48, 'List of events', 15, b=True)
    for i, (a, b) in enumerate((('20 ns', 'clk'), ('25 ns', 'rxd'), ('30 ns', 'clk'))): s.r(45, 75 + i * 42, 180, 34, 'b' if i == 0 else 'w', '%s   %s changes' % (a, b), 13.5, b=False, mono=False)
    s.r(330, 90, 160, 80, 'o', 'Change\nthe signal'); s.r(590, 90, 180, 80, 'g', 'Run every block\nthat uses it')
    s.l([(240, 92), (290, 92), (290, 130), (326, 130)], INK, 2, True); s.l([(490, 130), (586, 130)], INK, 2, True)
    s.path('M680,90 C680,20 410,20 410,86', INK, 2, arrow=True); s.t(545, 28, 'other signals change, still at the same time', 13, GREY)
    s.path('M680,170 C680,262 290,268 135,214', INK, 2, arrow=True); s.t(440, 212, 'nothing left to do: go to the next time in the list', 13, GREY)

@fig(S1 + 'race', 900, 330)
def _(s):
    for y, t, k, n, ok in ((30, 'Blocking:  a1 = d;  a2 = a1;  a3 = a2;', 'r', 'a', 0), (185, 'Nonblocking:  b1 <= d;  b2 <= b1;  b3 <= b2;', 'g', 'b', 1)):
        s.t(30, y + 5, t, 15, a='start', b=True, mono=True)
        s.t(30, y + 70, 'd = 1', 14, a='start', mono=True)
        for i in range(3):
            x = 130 + i * 130; v = '1' if not ok or i == 0 else '0'; s.r(x, y + 38, 70, 56, k if v == '1' else 'n', '%s%d = %s' % (n, i + 1, v), 14, mono=True)
            s.l([(x - 58 if i else x - 40, y + 66), (x - 4, y + 66)], RED if not ok else (GREEN if i == 0 else LINE), 2.4, True)
        s.t(30 + 100, y + 120, 'after the first clock edge', 13, GREY, 'start')
        s.t(540, y + 44, ('The lines run one after another.\nEach one already sees the new value,\nso the 1 falls through all three.' if not ok else 'All right-hand sides are read first,\nthen all registers change together.\nThe 1 moves one step per clock edge.'), 14.5, a='start')
    s.l([(20, 165), (880, 165)], LINE, 1)

@fig(S1 + 'fsm', 900, 330)
def _(s):
    P = {'IDLE': (90, 150), 'ADDR': (250, 150), 'WDATA': (410, 70), 'ACCESS': (560, 150), 'WAIT': (690, 150), 'CAPTURE': (820, 150), 'SEND': (690, 270), 'SENDING': (410, 270)}
    def e(a, b, t, tx, ty, d=None, c=INK, an='middle'):
        (x1, y1), (x2, y2) = P[a], P[b]
        if d: s.path(d, c, 2, arrow=True)
        else: s.l([(x1 + 50, y1), (x2 - 54, y2)], c, 2, True)
        s.t(tx, ty, t, 12.5, GREY if c == INK else c, an)
    e('IDLE', 'ADDR', 'W or R', 170, 140); e('ADDR', 'WDATA', '', 0, 0, 'M280,128 L360,84'); s.t(300, 92, 'after W', 12.5, GREY, 'end'); e('ADDR', 'ACCESS', 'after R', 400, 168); e('WDATA', 'ACCESS', '4 bytes are here', 505, 92, 'M460,78 L530,126', an='start')
    e('ACCESS', 'WAIT', '', 0, 0); e('WAIT', 'CAPTURE', '', 0, 0); e('CAPTURE', 'SEND', '', 0, 0, 'M812,174 L738,254'); e('SEND', 'SENDING', 'start a byte', 550, 250, 'M638,262 L468,262'); e('SENDING', 'SEND', 'more bytes', 550, 300, 'M464,280 L634,280')
    e('SENDING', 'IDLE', 'last byte is out', 268, 212, 'M356,264 L116,178', an='start')
    s.path('M90,174 C100,340 560,345 660,296', RED, 1.8, arrow=True, dash='6 4'); s.t(150, 318, 'unknown command', 12.5, RED, 'start')
    for n, (x, y) in P.items(): s.r(x - 52, y - 24, 104, 48, 'b' if n in ('IDLE', 'ADDR', 'WDATA') else 'o' if n in ('ACCESS', 'WAIT', 'CAPTURE') else 'g', n, 13.5, rx=24, mono=True)
    s.t(690, 40, 'orange: one clock cycle each, talks to the RAM', 13, ORANGE); s.t(690, 60, 'blue: waits for the PC      green: sends the reply', 13, GREY)
    s.t(872, 290, 'a damaged byte: from\nevery state to SEND', 12.5, RED, 'end')

@fig(S1 + 'sampling_bug', 900, 330)
def _(s):
    x, st = 130, 72; bits = '011101010'
    s.t(x - 14, 72, 'rxd', 14, a='end', mono=True); s.wave(x - 40, 54, '1', 40, 30); s.wave(x, 54, bits + '1', st, 30); s.l([(x, 54), (x, 84)], BLUE, 2.2)
    for i in range(10): s.t(x + i * st + st / 2, 42, 'start' if i == 0 else 'stop' if i == 9 else 'bit %d' % (i - 1), 12.5, GREY); s.l([(x + i * st, 50), (x + i * st, 256)], LINE, .8, dash='3 5')
    s.t(x - 14, 134, 'correct', 14, GREEN, 'end', True); s.t(x - 14, 214, 'with the bug', 14, RED, 'end', True)
    for i in range(1, 10): s.l([(x + (i + .5) * st, 150), (x + (i + .5) * st, 118)], GREEN, 2.4, True); s.t(x + (i + .5) * st, 168, (bits + '1')[i], 14, GREEN, mono=True)
    for i in range(0, 9): s.l([(x + (i + 1) * st - 3, 230), (x + (i + 1) * st - 3, 198)], RED, 2.4, True); s.t(x + (i + 1) * st - 6, 248, bits[i], 14, RED, mono=True, a='end')
    s.t(x, 282, 'The samples fall on the borders between two bits. If the bits are a little longer, each sample gets the bit before.', 13, GREY, 'start')
    s.t(x, 306, 'Correct samples have half a bit of room on both sides.', 13, GREY, 'start')

@fig(S1 + 'testbench', 900, 280)
def _(s):
    s.r(20, 20, 860, 240, 'n', fill='#f8fafc', rx=12); s.t(38, 46, 'tb_uart_tx  (no ports)', 15, a='start', b=True, mono=True)
    s.r(50, 90, 200, 70, 'b', 'Stimulus', sub='clock, reset, tx_data'); s.r(370, 90, 170, 70, 'o', 'uart_tx', sub='the design under test', mono=True); s.r(660, 90, 190, 70, 'g', 'Checker', sub='compares every bit')
    s.r(370, 190, 170, 52, 'y', 'Expected value', sub='from the UART rules'); s.l([(250, 125), (366, 125)], BLUE, 2.4, True); s.t(308, 114, 'reg', 13, GREY, mono=True); s.l([(540, 125), (656, 125)], ORANGE, 2.4, True); s.t(598, 114, 'wire: txd', 13, GREY, mono=True)
    s.l([(150, 160), (150, 216), (366, 216)], INK, 2, True); s.t(255, 208, 'the same byte', 13, GREY); s.l([(540, 216), (755, 216), (755, 164)], INK, 2, True); s.t(765, 215, 'PASS or FAIL', 13.5, a='start', b=True)

@fig(S1 + 'mutation', 900, 220)
def _(s):
    for y, k, a, b, c, d in ((30, 'g', 'Good design', 'must pass', 'PASS', 'g'), (120, 'r', 'Design with a bug', 'must fail', 'FAIL', 'g')):
        s.r(30, y, 190, 60, k, a); s.r(330, y, 160, 60, 'b', 'Your test'); s.l([(220, y + 30), (326, y + 30)], INK, 2.2, True); s.l([(490, y + 30), (596, y + 30)], INK, 2.2, True); s.r(600, y, 110, 60, d, c, 18); s.t(730, y + 35, b, 14.5, a='start')
    s.t(30, 208, 'If the test passes with a bug inside, the test has a hole. Coverage alone does not tell you that.', 13.5, GREY, 'start')


@fig('01_rtl_simulation/sampling', 900, 240)
def _(s):
    x, st = 130, 72; bits = '0111010101'; s.t(x - 50, 78, 'rxd', 14, a='end', mono=True); s.l([(x - 40, 56), (x, 56), (x, 90)], BLUE, 2.2); s.wave(x, 56, bits, st, 34, BLUE)
    for i, n in enumerate(['start'] + ['bit %d' % k for k in range(8)] + ['stop']): s.t(x + (i + .5) * st, 44, n, 12.5, GREY)
    for i in range(10): s.l([(x + (i + .5) * st, 150), (x + (i + .5) * st, 100)], GREEN, 2.2, True); s.t(x + (i + .5) * st, 168, bits[i], 14, GREEN, b=True)
    s.dim(x, x + st / 2., 196, '217', INK, False); s.dim(x + st / 2., x + 1.5 * st, 196, '434', INK, False); s.dim(x + 1.5 * st, x + 2.5 * st, 196, '434', INK, False); s.t(x + 2.7 * st, 201, 'clock cycles', 13, GREY, 'start')
