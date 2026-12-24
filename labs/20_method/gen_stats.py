"""Test data for tb_stats.sv: 16 samples, then the mean and the variance, one block in each line."""
import random
random.seed(20)
blocks = [[0] * 16, [255] * 16, [0, 255] * 8, [255] + [0] * 15, list(range(16))]
for n in range(195):
    m, w = random.randint(0, 255), random.choice([1, 4, 20, 255])
    blocks.append([min(255, max(0, m + random.randint(-w, w))) for i in range(16)])
for x in blocks:
    s1, s2 = sum(x), sum(v * v for v in x)
    print(' '.join('%d' % v for v in x + [(s1 + 8) // 16, (16 * s2 - s1 * s1 + 128) // 256]))
