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
 '00_modelsim_window': [('n', 160, 330, 'Sim: the modules,\none inside the other', (90, 200)), ('n', 480, 330, 'Objects: the signals of the\nmodule you clicked on the left', (400, 215)), ('n', 1240, 330, 'Wave: empty until\nyou add signals', (1240, 240)), ('n', 1000, 885, 'Transcript: type commands here and read the messages', (300, 910)), ('n', 1000, 590, 'tabs of the windows', (690, 815))],
 '00_press_wave': [('n', 480, 200, 'left', (505, 48)), ('n', 660, 260, 'both are 1, so run is 1', (810, 84)), ('n', 260, 560, 'the tab: click it if you see the source file', (40, 695)), ('n', 640, 560, 'time', (640, 640))],
 '00_blink_modelsim': [('n', 420, 200, 'the reset ends', (375, 66)), ('n', 700, 200, 'lamp changes at every rising edge', (538, 88), (708, 88))],
 '00_blink_schematic': [('n', 487, 30, 'one flip-flop', (487, 66)), ('n', 180, 275, 'the inverted output goes back to the input', (320, 267))],
 '01_two_sums': [('v', 398, 20, 290), ('n', 520, 260, '2. first edge: 10 goes in', (400, 235)), ('v', 814, 20, 290), ('n', 700, 310, '3. fourth edge: the sum is complete', (812, 270)), ('n', 300, 310, '1. the sum is ready at once', (344, 204))],
 '01_adder_schematic': [('n', 60, 200, 'half adder', (178, 186)), ('n', 480, 30, 'three full adders', (380, 94), (505, 60), (620, 30)), ('n', 60, 90, 'a, b', (40, 125)), ('n', 830, 110, 's', (845, 74))],
 '02_sum_not_cleared': [('n', 330, 262, '1. packet 1: the checksum is right', (490, 214)), ('n', 760, 262, '3. packet 2: wrong', (754, 224)), ('n', 545, 235, '2. sum starts at 152', (560, 168))],
 '02_unknown_sum': [('n', 330, 225, 'sum has no value', (330, 170)), ('n', 640, 262, 'ok has no value either', (610, 222))],
 '02_traffic_wave': [('v', 311, 20, 180), ('v', 325, 60, 180), ('n', 250, 200, '1. a car comes', (309, 178)), ('n', 460, 200, '2. the next edge changes the state', (328, 170)), ('n', 770, 220, '3. the timer starts at 0 in every state', (660, 108))],
 '03_gcd_wave': [('n', 270, 335, '1. load: 48 and 18 go in', (355, 178)), ('n', 545, 335, '2. y is larger: sub_y is 1', (518, 135)), ('n', 790, 335, '3. equal, so done is 1', (714, 262))],
 '03_stage_wave': [('n', 320, 408, '1. 1002 is valid, but nobody takes it', (275, 322)), ('n', 690, 408, '2. next comes 1003: 1002 is lost', (637, 358))],
 '03_fifo_wave': [('n', 330, 290, '1. eight items inside: in_ready is 0', (490, 90)), ('n', 600, 340, '2. nobody writes, rd runs after wr', (610, 160)), ('n', 810, 290, '3. empty', (757, 220))],
 '03_async_fifo_wave': [('n', 330, 290, '1. the write pointer moves', (272, 123)), ('n', 640, 340, '2. the read side sees it two edges of rclk later', (330, 180))],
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
