"""Draws docs/06_accelerator/images/digit_layers.png: digit number 7 on its way through the network. Needs Pillow."""
import os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'labs', '24_network'))
import model
pixels = model.digits()[int(sys.argv[1]) if len(sys.argv) > 1 else 0][1]; conv, pool, score = model.run(model.load(), pixels)
page = Image.new('L', (1400, 560), 255); d = ImageDraw.Draw(page); font = ImageFont.truetype('times.ttf', 25)
def show(values, size, x, y, side):                      # black = large
    m = max(values) or 1; z = side // size
    for i, v in enumerate(values):
        a, b = x + i % size * z, y + i // size * z
        d.rectangle([a, b, a + z - 1, b + z - 1], fill=255 - v * 255 // m, outline=215)
    d.rectangle([x - 1, y - 1, x + size * z, y + size * z], outline=0)
show(pixels, 14, 30, 150, 252); d.text((30, 420), 'picture, 14 x 14', 0, font)
for k in range(4):
    x, y = 400 + k % 2 * 210, 50 + k // 2 * 220
    show(conv[k::4], 12, x, y, 180); d.text((x, y - 34), 'channel %d' % k, 0, font)
    x = 870 + k % 2 * 130; show(pool[k::4], 6, x, y + 40, 96); d.text((x, y + 6), 'channel %d' % k, 0, font)
d.text((400, 480), 'after the convolution, 12 x 12', 0, font); d.text((850, 480), 'after the pooling, 6 x 6', 0, font)
low, high = min(score), max(score)
for i, s in enumerate(score):
    y = 40 + i * 43; d.text((1165, y), str(i), 0, font); w = int((s - low) * 190 / (high - low))
    d.rectangle([1190, y + 4, 1192 + w, y + 24], fill=0 if s == high else 190, outline=0)
d.text((1165, 480), 'ten scores', 0, font)
page.save(os.path.join(HERE, '..', '06_accelerator', 'images', 'digit_layers.png'))
