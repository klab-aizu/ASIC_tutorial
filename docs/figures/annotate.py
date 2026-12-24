"""Draw labels on the screenshots:  python3 docs/figures/annotate.py [part of a name]
Reads docs/figures/raw/<chapter>_<name>.png, writes docs/<chapter folder>/images/<name>.png (needs Pillow).
To translate the pictures, change the texts in A and run it again."""
import glob, math, os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); EDGE = INK = (0, 0, 0); FILL = (255, 255, 255)
FONTS = [os.environ.get('LABEL_FONT', ''), 'times.ttf', 'LiberationSerif-Regular.ttf', 'DejaVuSerif.ttf', '/usr/share/fonts/dejavu/DejaVuSerif.ttf']

def font(size):
    for f in FONTS:
        try: return ImageFont.truetype(f, size)
        except (IOError, OSError): pass
    raise SystemExit('no font found: set LABEL_FONT to a .ttf file')

# ('n', x, y, text, (tx, ty), ...)  label with its centre at x, y and an arrow to every target
# ('b', x1, y1, x2, y2)             box        ('h', x1, x2, y, text)  length with arrows at both ends
# ('v', x, y1, y2)                  dashed vertical line
A = {
 '00_inverters': [('n', 250, 45, 'VPWR', (215, 92)), ('n', 250, 488, 'VGND', (215, 432)), ('n', 250, 200, 'PMOS', (150, 200)), ('n', 250, 340, 'NMOS', (150, 345)), ('n', 860, 45, 'gates', (610, 150), (690, 150))],
 '01_breakpoint': [('n', 740, 429, 'the simulation stops at this line', (545, 429))],
 '01_bug_byte': [('b', 268, 98, 912, 153), ('n', 560, 330, 'compare these signals with the correct run', (560, 158))],
 '01_coverage': [('n', 480, 180, 'never taken', (402, 236)), ('n', 110, 300, 'taken', (220, 250))],
 '01_first_byte': [('h', 271, 325, 300, 'start'), ('h', 325, 752, 340, '8 data bits, lowest bit first'), ('h', 752, 806, 300, 'stop'), ('v', 271, 80, 345), ('v', 325, 80, 345), ('v', 752, 80, 345), ('v', 806, 80, 345), ('n', 690, 235, 'the byte is ready', (780, 132))],
 '01_memory': [('n', 330, 110, 'the word we wrote', (120, 38)), ('n', 600, 300, 'x: never written', (600, 215))],
 '01_modelsim_loaded': [('n', 170, 480, '1. modules', (100, 300)), ('n', 475, 380, '2. signals of the\nselected module', (420, 260)), ('n', 475, 660, '3. processes', (420, 560)), ('n', 1110, 480, '4. waveforms'), ('n', 1110, 858, '5. Transcript: commands and messages')],
 '01_ram_read': [('v', 424, 40, 330), ('v', 555, 40, 330), ('v', 620, 40, 330), ('v', 686, 40, 330), ('n', 424, 350, '1. csb goes low'), ('n', 555, 390, '2. RAM takes the address'), ('n', 620, 430, '3. data comes out'), ('n', 715, 350, '4. we store it')],
 '01_tx_first': [('h', 291, 332, 415, 'start'), ('h', 332, 657, 450, '8 data bits'), ('h', 657, 698, 415, 'stop'), ('v', 291, 115, 455), ('v', 332, 115, 455), ('v', 657, 115, 455), ('v', 698, 115, 455), ('n', 450, 89, 'tx_start: one cycle', (297, 89))],
 '01_write_read': [('h', 270, 545, 330, "write: 'W', address, 4 bytes"), ('h', 545, 590, 375, "'K'"), ('h', 590, 683, 330, "'R', address"), ('h', 683, 868, 375, '4 bytes come back'), ('v', 545, 80, 375), ('v', 590, 80, 375), ('v', 683, 80, 375), ('n', 400, 288, 'write to the RAM', (543, 186))],
 '02_genus_schematic': [('n', 770, 120, 'receiver', (770, 172)), ('n', 980, 610, 'controller', (980, 562)), ('n', 1160, 500, 'transmitter', (1160, 452)), ('n', 780, 725, 'RAM', (780, 676)), ('n', 480, 600, 'constants', (566, 540))],
 '02_latch': [('n', 1190, 240, 'latch: made by mistake', (1190, 295)), ('n', 1300, 440, 'a normal flip-flop', (1200, 480)), ('n', 700, 260, 'the case', (752, 325)), ('n', 480, 750, 'a and b joined: two drivers', (560, 690)), ('n', 1010, 700, 'no driver', (1116, 636))],
 '02_rx_elaborated': [('n', 1100, 340, 'shift register sh', (1110, 418)), ('n', 1110, 610, 'rx_data', (1245, 610)), ('n', 640, 90, 'a multiplexer', (806, 143))],
 '02_rx_mapped': [('n', 1000, 250, 'gates from the library', (1045, 465)), ('n', 1240, 700, 'flip-flops', (1314, 500))],
 '02_slowest_path': [('n', 490, 190, 'data from the RAM', (430, 300)), ('n', 514, 420, 'multiplexer', (514, 352)), ('n', 718, 230, 'nor2_1', (718, 295)), ('n', 960, 410, 'end of the path:\nflip-flop out_reg[6]', (890, 330))],
 '03_clock_tree': [('n', 160, 530, 'clk comes in here', (44, 450)), ('n', 330, 310, 'clock pin of the RAM', (150, 416)), ('n', 480, 380, 'the net from clk to the buffers', (320, 440))],
 '03_ctd': [('n', 740, 70, 'clk pin', (560, 85)), ('n', 440, 190, 'buffers', (295, 112)), ('n', 760, 410, 'flip-flops', (600, 498)), ('n', 230, 480, 'RAM', (103, 570)), ('n', 160, 290, 'delay grows\ndownwards', (50, 330))],
 '03_exp_ram_bottom': [('n', 230, 780, 'cells, far from the pins', (134, 640)), ('n', 560, 640, 'wires to the RAM', (455, 745)), ('n', 600, 420, 'a detour around the RAM', (748, 476)), ('n', 400, 310, 'free rows, not used', (400, 235))],
 '03_exp_too_small': [('n', 430, 330, 'violations', (310, 485)), ('n', 700, 690, 'only 4 rows for all cells', (600, 566))],
 '03_floorplan': [('n', 250, 803, 'chip edge', (250, 773)), ('n', 180, 580, 'pins', (76, 480)), ('n', 414, 590, 'data pins of the RAM', (414, 664)), ('n', 640, 270, 'halo', (748, 300)), ('n', 600, 715, 'cell rows'), ('n', 430, 380, 'RAM')],
 '03_one_net': [('n', 590, 330, 'RAM pin', (438, 350)), ('n', 590, 420, 'met4', (436, 430)), ('n', 590, 490, 'met3', (432, 486)), ('n', 590, 590, 'met2, down to the gate', (426, 570))],
 '03_placed': [('n', 700, 400, 'RAM pins', (560, 471)), ('n', 640, 640, 'cells', (470, 545)), ('n', 250, 640, 'too many wires here', (434, 497))],
 '03_placed_ctrl': [('n', 760, 640, 'the controller', (560, 540)), ('n', 200, 700, 'other cells', (255, 590)), ('n', 150, 130, 'pins of the chip', (46, 216))],
 '03_placed_tx': [('n', 640, 700, 'the transmitter', (440, 606))],
 '03_power': [('n', 600, 250, 'ring', (690, 174)), ('n', 480, 330, 'met5 stripe', (330, 398)), ('n', 260, 640, 'met1 rail', (115, 562)), ('n', 640, 610, 'met4 stripe', (484, 668))],
 '03_routed': [('n', 560, 610, 'most wires are here', (360, 680)), ('n', 210, 560, 'pins', (74, 480))],
 '03_routed_zoom': [('n', 640, 340, 'met4 stripe, VGND', (426, 440)), ('n', 180, 330, 'via to met5', (198, 434)), ('n', 640, 140, 'edge of the RAM', (430, 174))],
 '03_short': [('n', 200, 180, 'the original wire', (346, 245)), ('n', 720, 340, 'our extra shape', (540, 434)), ('n', 600, 600, 'marker of the violation', (430, 468))],
 '04_clk_to_q': [('v', 410, 45, 320), ('n', 240, 340, '1. clk', (406, 62)), ('n', 330, 400, '2. s1_CLK: 0.275 ns later', (414, 258)), ('n', 600, 340, '3. s1_Q: 0.847 ns later', (433, 275)), ('n', 700, 400, '4. s2_Q, in the next cycle', (781, 312))],
 '04_gds_full': [('n', 653, 420, 'bit cells'), ('n', 415, 300, 'row decoders', (415, 410)), ('n', 653, 720, 'read and write circuits'), ('n', 850, 850, 'our logic', (640, 905)), ('n', 1040, 420, 'power ring', (1150, 480))],
 '04_gds_zoom': [('n', 480, 60, 'met4 stripes', (222, 140), (308, 118)), ('n', 760, 200, 'rows of standard cells', (610, 285))],
 '04_lab_open': [('n', 800, 340, 'the gap', (604, 446)), ],
 '04_lab_short': [('n', 760, 330, 'our extra piece', (616, 450))],
 '04_markers': [('n', 610, 270, 'the marked place', (610, 480)), ('n', 1330, 420, '1. choose a rule', (965, 345)), ('n', 1330, 220, '2. choose a marker', (1120, 298)), ('n', 1280, 690, '3. details', (1100, 565))],
 '04_nor2': [('n', 840, 70, 'VPWR', (640, 70)), ('n', 840, 690, 'VGND', (640, 690)), ('n', 900, 240, 'two PMOS in series', (620, 250)), ('n', 900, 560, 'two NMOS', (620, 567)), ('n', 340, 380, 'gate', (520, 390)), ('n', 330, 200, 'no contact here', (560, 240)), ('n', 960, 330, 'edge of the N-well', (784, 312))],
 '04_nwell_gap': [('v', 574, 380, 690), ('v', 689, 380, 690), ('h', 574, 689, 535, '0.73 um'), ('n', 632, 740, 'the rule wants 1.27 um')],
 '04_ram_read': [('n', 480, 320, '1. address and csb', (570, 150)), ('n', 640, 370, '2. falling edge', (693, 158)), ('n', 740, 320, '3. data', (729, 221)), ('n', 790, 420, '4. next rising edge', (810, 148))],
 '04_setup_violation': [('n', 480, 200, '1. D changes', (603, 94)), ('n', 560, 260, '2. clock edge', (613, 113)), ('n', 740, 210, '3. Q is unknown', (650, 130))],
 '05_endpoints': [('n', 1220, 110, 'how many fail, worst slack, total', (1375, 176)), ('n', 800, 760, 'one line for each endpoint', (325, 690)), ('n', 1080, 800, 'opens the path', (1080, 880))],
 '05_gated_clock': [('n', 330, 240, '1. csb goes low', (483, 74)), ('n', 420, 310, '2. gate changes', (485, 112)), ('n', 620, 250, '3. one clock pulse', (556, 134)), ('n', 730, 310, '4. data comes out', (590, 170))],
 '05_path_inspector': [('n', 600, 250, 'too late', (770, 86)), ('n', 640, 640, 'share of each cell', (592, 515)), ('n', 370, 700, 'slack', (200, 750))],
 '05_path_schematic': [('n', 351, 40, 'start', (351, 100)), ('n', 1000, 60, 'the slow buffer', (1000, 135)), ('n', 1431, 60, 'end', (1431, 150)), ('n', 700, 270, 'clock', (700, 221))],
 '06_chip_gds': [('n', 400, 379, 'rxd', (240, 379)), ('n', 400, 645, 'clk', (240, 645)), ('n', 400, 812, 'rst_n', (240, 812)), ('n', 407, 230, 'VSSA', (407, 170)), ('n', 592, 230, 'VCCD', (592, 170)), ('n', 894, 230, 'VSSD', (894, 170)), ('n', 960, 380, 'VDDA', (1110, 380)), ('n', 960, 645, 'txd', (1110, 645)), ('n', 960, 814, 'VSSIO', (1110, 814)), ('n', 404, 960, 'VCCD', (404, 1020)), ('n', 709, 960, 'VSSD', (709, 1020)), ('n', 892, 960, 'VDDIO', (892, 1020))],
 '06_clk_pad': [('n', 330, 690, 'edge of the clock pad', (164, 560)), ('n', 330, 240, 'wires to the pad', (180, 340)), ('n', 560, 480, 'ring of the core', (338, 540))],
 '06_empty_die': [('n', 180, 60, 'edge of the chip', (283, 120)), ('n', 674, 400, 'core'), ('n', 130, 400, 'signal pads', (287, 261), (287, 431), (287, 536)), ('n', 1210, 330, 'signal pad', (1068, 430))],
 '06_pad_layout': [('b', 247, 80, 645, 480), ('n', 446, 60, 'bond pad'), ('n', 446, 510, 'output transistors, below the bond pad', (320, 440), (573, 440)), ('n', 1190, 130, 'pins to the core', (1340, 270))],
 '06_pad_ring': [('n', 560, 340, 'power strap', (390, 292)), ('n', 330, 135, 'spacers', (245, 190)), ('n', 330, 480, 'signal pads', (180, 352), (180, 492), (180, 580))],
 '06_rails': [('n', 420, 60, 'VCCD pin to the core', (258, 78)), ('n', 960, 90, 'connection cell', (830, 155)), ('n', 640, 690, 'a spacer', (520, 600))],
 '06_ring_gap': [('n', 760, 450, 'a gap of 1 um: all rails are cut', (500, 450))],
 '06_side_full': [('n', 560, 180, 'filled with spacers', (310, 300))],
 '06_side_pads': [('h', 256, 360, 440, '83 um'), ('h', 455, 560, 440, '83 um'), ('h', 586, 691, 440, '83 um'), ('h', 784, 889, 440, '83 um'), ('h', 985, 1089, 440, '83 um')],
 '06_straps': [('n', 700, 380, 'strap on met3', (448, 330)), ('n', 700, 130, 'vias to the ring', (430, 168)), ('n', 700, 640, 'pin of the pad', (446, 662))],
}

def colours(im, pts):
    """(line, edge): white on a dark background, black on a light one"""
    W, H = im.size; v = sorted(sum(im.getpixel((min(max(int(x), 0), W - 1), min(max(int(y), 0), H - 1)))) for x, y in pts)
    return (FILL, EDGE) if v[len(v) // 2] < 380 else (EDGE, FILL)

def arrow(im, d, a, b, w):
    c, e = colours(im, [(a[0] + (b[0] - a[0]) * k / 40., a[1] + (b[1] - a[1]) * k / 40.) for k in range(41)])
    d.line([a, b], fill=e, width=w + 2); d.line([a, b], fill=c, width=w)
    t = math.atan2(b[1] - a[1], b[0] - a[0]); n = 5 * w
    d.polygon([b] + [(b[0] - n * math.cos(t + s), b[1] - n * math.sin(t + s)) for s in (.42, -.42)], fill=c, outline=e)

def label(d, x, y, text, f, W, H):
    x1, y1, x2, y2 = d.multiline_textbbox((0, 0), text, font=f, align='center'); w, h = x2 - x1, y2 - y1; p = f.size * .4
    x = min(max(x, w / 2 + p + 3), W - w / 2 - p - 3); y = min(max(y, h / 2 + p + 3), H - h / 2 - p - 3)
    d.rectangle([int(v) for v in (x - w / 2 - p, y - h / 2 - p, x + w / 2 + p, y + h / 2 + p)], fill=FILL, outline=EDGE, width=2)
    d.multiline_text((x - w / 2 - x1, y - h / 2 - y1), text, font=f, fill=INK, align='center')

def draw(name, items, out):
    im = Image.open(os.path.join(HERE, 'raw', name + '.png')).convert('RGB'); W, H = im.size; d = ImageDraw.Draw(im); f = font(max(15, int(W * .0185))); w = max(2, W // 500)
    for i in items:
        if i[0] == 'v':
            c, e = colours(im, [(i[1] + 4, y) for y in range(i[2], i[3], 8)])
            for y in range(i[2], i[3], 10): d.line([(i[1], y), (i[1], min(y + 6, i[3]))], fill=c, width=2)
        if i[0] == 'b': d.rectangle((i[1] - 2, i[2] - 2, i[3] + 2, i[4] + 2), outline=FILL, width=w + 5); d.rectangle(i[1:5], outline=EDGE, width=w + 1)
        if i[0] == 'h':
            m = (i[1] + i[2]) / 2.; arrow(im, d, (m, i[3]), (i[1], i[3]), w); arrow(im, d, (m, i[3]), (i[2], i[3]), w)
        if i[0] == 'n':
            for t in i[4:]: arrow(im, d, (i[1], i[2]), t, w)
    for i in items:
        if i[0] == 'n': label(d, i[1], i[2], i[3], f, W, H)
        if i[0] == 'h': label(d, (i[1] + i[2]) / 2., i[3] + f.size * 1.5, i[4], f, W, H)
    im.quantize(128, dither=Image.Dither.NONE).save(out, optimize=True)

n = 0
for name, items in A.items():
    if len(sys.argv) > 1 and sys.argv[1] not in name: continue
    folder = glob.glob(os.path.join(HERE, '..', name[:2] + '_*'))[0]; draw(name, items, os.path.join(folder, 'images', name[3:] + '.png')); n += 1
print('%d screenshots' % n)
