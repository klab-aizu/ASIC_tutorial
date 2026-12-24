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
 '01_new_name': [('n', 420, 98, '1. the name', (150, 128)), ('n', 480, 270, '2. the folder work of the course', (215, 166))],
 '01_new_sources': [('n', 640, 330, 'the file is in the list', (715, 246)), ('n', 200, 330, 'click Add Files', (300, 385))],
 '01_add_file': [('n', 330, 200, 'click the file, then Open', (105, 94), (650, 352))],
 '01_new_board': [('n', 250, 110, '1. click Boards', (140, 168)), ('n', 560, 330, '2. type kv260', (240, 363)), ('n', 330, 560, '3. click the board', (175, 432))],
 '01_new_summary': [],
 '01_window': [('n', 150, 330, 'Flow Navigator:\nthe steps, from\ntop to bottom', (110, 145)), ('n', 560, 265, 'Sources: your files', (380, 222)), ('n', 1050, 470, 'Project Summary', (1050, 330)), ('n', 640, 710, 'Messages, reports and the Tcl Console, one tab for each', (360, 556), (275, 556))],
 '01_elaborated': [('n', 450, 440, '1. click here', (190, 523)), ('n', 1050, 470, '2. five gates, as in the code', (880, 420), (1070, 385))],
 '01_launch': [],
 '01_synth_done': [('n', 235, 118, 'choose this one', (150, 178))],
 '01_lut_schematic': [('n', 460, 290, '1. the schematic button', (292, 178)), ('n', 1130, 440, '2. all five gates are in this LUT', (1010, 385))],
 '01_lut_clicked': [('n', 1150, 450, '1. click the LUT', (1025, 372)), ('n', 480, 440, '2. open this tab', (590, 474))],
 '01_truth_table': [('n', 450, 170, 'one line for each input,\none bit of memory for each line', (105, 168)), ('n', 480, 30, 'the function that Vivado has found', (170, 72))],
 '01_find_lut': [('n', 480, 440, '1. click the LUT, then press F9', (365, 347)), ('n', 1060, 215, '2. here it is', (957, 286))],
 '01_slice': [('n', 480, 130, 'our LUT', (325, 205)), ('n', 130, 520, '8 LUTs', (270, 440), (270, 605)), ('n', 540, 345, 'multiplexers that\njoin LUTs', (445, 312), (485, 420)), ('n', 480, 575, 'the carry chain for adders', (480, 522)), ('n', 540, 730, '16 flip-flops', (630, 650), (630, 790))],
 '01_chip': [('n', 150, 400, 'the ARM processors', (242, 480)), ('n', 760, 60, 'our LUT', (606, 90)), ('n', 620, 820, 'the FPGA: columns of LUTs, DSPs and memories', (420, 700), (680, 700))],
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
    im = Image.open(os.path.join(HERE, 'raw', name + '.png')).convert('RGB'); W, H = im.size; d = ImageDraw.Draw(im); f = font(max(15, int(W * .0165))); w = max(2, W // 500)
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
    im.quantize(200, dither=Image.Dither.NONE).save(out, optimize=True)

n = 0
for name, items in A.items():
    if len(sys.argv) > 1 and sys.argv[1] not in name: continue
    folder = glob.glob(os.path.join(HERE, '..', name[:2] + '_*'))[0]; draw(name, items, os.path.join(folder, 'images', name[3:] + '.png')); n += 1
print('%d screenshots' % n)
