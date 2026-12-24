"""Makes the test picture for tb_conv3.sv, 64 x 48 pixels, and the right answers for two kernels."""
import math, random
W, H = 64, 48
random.seed(3)
def pixel(x, y):
    v = 60 + x                                                       # it gets brighter to the right
    if 6 <= x < 26 and 8 <= y < 30: v = 210                          # a bright box
    if 11 <= x < 21 and 13 <= y < 25: v = 40                         # with a dark one inside
    if math.hypot(x - 45, y - 18) < 11: v = 230                      # a disc
    if abs((x - 8) * 0.25 - (y - 34)) < 1.5 and 8 <= x < 58: v = 20  # a line
    return min(255, max(0, v + random.randint(-12, 12)))             # noise
img = [[pixel(x, y) for x in range(W)] for y in range(H)]
def conv(kernel, shift):
    for y in range(H - 2):
        for x in range(W - 2):
            s = sum(kernel[3 * r + c] * img[y + r][x + c] for r in range(3) for c in range(3))
            yield min(255, max(0, s >> shift))
for row in img: print(' '.join('%d' % v for v in row))
for kernel, shift in (([1, 2, 1, 2, 4, 2, 1, 2, 1], 4), ([-1, -1, -1, -1, 8, -1, -1, -1, -1], 0)):
    print(' '.join('%d' % v for v in conv(kernel, shift)))
