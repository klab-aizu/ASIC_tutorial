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
 '01_inv_kl': [('n', 420, 80, 'VPWR', (640, 172)), ('n', 420, 840, 'VGND', (640, 840)), ('n', 440, 350, 'PMOS', (715, 350)), ('n', 440, 700, 'NMOS', (715, 700)), ('n', 440, 560, 'pin A', (695, 561)), ('n', 1130, 561, 'pin Y', (840, 561)), ('n', 1130, 440, 'edge of the N-well', (971, 440)), ('n', 1130, 250, 'gate (poly)', (775, 252)), ('n', 1240, 860, 'list of the layers', (1400, 700))],
 '05_magic_nmos': [('n', 760, 330, 'poly', (540, 330)), ('n', 250, 520, 'diffusion', (450, 600)), ('n', 760, 470, 'transistor', (532, 610)), ('n', 760, 690, 'the box', (627, 660)), ('n', 640, 130, 'yellow: no error', (465, 54)), ('n', 880, 230, 'layers to draw with', (1045, 230)), ('n', 640, 815, 'console', (430, 815))],
 '05_magic_error': [('n', 640, 130, 'red: two errors', (468, 54)), ('n', 800, 540, 'too narrow and too close', (582, 580)), ('n', 640, 812, 'answer of drc why', (320, 812))],
 '05_magic_inv': [('n', 750, 172, 'tap, VPWR', (590, 172)), ('n', 270, 290, 'PMOS', (520, 300)), ('n', 270, 440, 'A', (485, 441)), ('n', 750, 474, 'Y', (570, 474)), ('n', 270, 550, 'NMOS', (520, 550)), ('n', 750, 680, 'tap, VGND', (590, 680)), ('n', 800, 330, 'N-well', (630, 330))],
 '05_magic_rules': [('n', 110, 530, '1'), ('n', 303, 530, '2'), ('n', 477, 530, '3'), ('n', 599, 530, '4'), ('n', 745, 530, '5'), ('n', 925, 530, '6')],
 '05_drc_markers': [('n', 330, 430, '1. open By Category,\nchoose a rule', (560, 339)), ('n', 1180, 270, '2. click on a marker', (960, 360)), ('n', 1180, 600, '3. details', (980, 600)), ('n', 250, 640, 'the layout jumps\nto the marker'), ('n', 1230, 800, 'show and hide layers', (1400, 700))],
 '06_lvs1_gap': [('n', 800, 380, 'the gap', (570, 473))],
 '01_import': [('n', 520, 170, 'menus', (420, 16)), ('n', 330, 210, 'toolbar', (300, 100)), ('n', 430, 480, 'empty rows for the cells'), ('n', 290, 660, 'all pins are still in one corner', (112, 782)), ('n', 680, 600, 'show and select layers', (860, 520)), ('n', 620, 740, 'position of the mouse', (850, 845))],
 '01_first_full': [('n', 390, 163, 'RAM u_ram_w'), ('n', 390, 528, 'RAM u_ram_x'), ('n', 660, 345, 'free space', (520, 345)), ('n', 100, 220, 'pins', (198, 325)), ('n', 660, 230, 'the gates', (380, 345)), ('n', 100, 520, 'supply ring', (212, 520))],
 '01_first_zoom': [('n', 640, 160, 'met5: supply', (560, 120)), ('n', 90, 560, 'met4: supply', (135, 480), (195, 430)), ('n', 420, 560, 'met2: a signal', (342, 500)), ('n', 620, 420, 'met1: supply rail', (600, 368)), ('n', 330, 250, 'cells', (400, 285))],
 '02_floorplan': [('n', 390, 163, 'RAM u_ram_w'), ('n', 390, 528, 'RAM u_ram_x'), ('n', 90, 230, 'pins', (196, 325)), ('n', 660, 345, 'rows for the gates', (480, 345)), ('n', 660, 230, 'data pins of the RAM', (440, 298)), ('n', 660, 80, 'edge of the block', (568, 110))],
 '02_taps': [('n', 380, 110, 'tap cells', (239, 66), (239, 120)), ('n', 560, 285, 'halo: no cells'), ('n', 400, 500, 'RAM')],
 '02_power': [('n', 80, 463, 'ring', (212, 463)), ('n', 660, 160, 'met5 stripe', (520, 178)), ('n', 660, 345, 'met4 stripes and met1 rails', (500, 345)), ('n', 560, 650, 'supply pin', (392, 662))],
 '02_power_zoom': [('n', 252, 50, 'RAM'), ('n', 503, 164, 'halo: no stripe on met4 here'), ('n', 600, 300, 'met5 stripe', (560, 236)), ('n', 200, 470, 'met4 stripe', (375, 420)), ('n', 560, 480, 'met1 rail', (480, 435)), ('n', 200, 310, 'via', (380, 238))],
 '02_pins_error': [('n', 170, 440, 'stripe, VPWR', (300, 470)), ('n', 560, 420, 'wire to the pin', (385, 352)), ('n', 610, 130, 'markers of the errors', (430, 205), (240, 230)), ('n', 150, 130, 'RAM')],
 '02_wrong_routes': [('n', 80, 150, 'wires to the pins', (222, 200)), ('n', 670, 194, 'wires to the pins', (545, 220)), ('n', 670, 430, 'the antenna violation', (440, 370))],
 '03_placed': [('n', 660, 349, 'free rows', (560, 349)), ('n', 120, 130, 'RAM pins at the side', (60, 60)), ('n', 330, 170, 'RAM pins', (320, 254)), ('n', 330, 520, 'blue lines: connections', (490, 480)), ('n', 330, 349, 'the gates')],
 '03_path': [('n', 120, 490, 'the path comes from here', (30, 392)), ('n', 560, 330, 'each box is a gate', (345, 300)), ('n', 160, 150, 'blue: connections to other gates', (200, 222)), ('n', 330, 640, 'RAM')],
 '03_clock': [('n', 90, 590, 'clk', (6, 470)), ('n', 330, 90, 'clock pin of u_ram_w', (184, 187)), ('n', 330, 610, 'clock pin of u_ram_x', (180, 518)), ('n', 620, 590, 'white: the clock nets', (560, 440))],
 '03_ctd': [('n', 800, 180, 'the pin clk', (572, 78)), ('n', 330, 200, '17 buffers', (155, 85), (296, 85)), ('n', 330, 380, 'flip-flops', (190, 456)), ('n', 180, 300, 'time in ns', (22, 250))],
 '04_one_net': [('n', 90, 130, 'buffer', (196, 200)), ('n', 280, 130, 'met1', (270, 200)), ('n', 480, 340, 'met2', (328, 340)), ('n', 560, 420, 'met3', (380, 476)), ('n', 600, 130, 'RAM'), ('n', 600, 590, 'pin of the RAM', (418, 479))],
 '05_fill': [('n', 520, 330, 'fill on met2', (655, 260), (648, 340)), ('n', 640, 610, 'a real wire', (500, 590))],
 '07_reader': [('n', 100, 180, 'pins', (66, 330)), ('n', 640, 40, 'supply ring', (560, 68))],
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
