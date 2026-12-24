"""Session 20: three ways to calculate the variance of 16 samples, compared with the exact value.
Run it with:  python labs/20_method/model.py"""
from __future__ import division, print_function
import random

def exact(x):                                  # the textbook, with real numbers
    m = sum(x) / 16
    return sum((v - m) ** 2 for v in x) / 16

def rounded_mean(x):                           # the textbook, but the mean is a whole number
    m = (sum(x) + 8) // 16
    return sum((v - m) ** 2 for v in x) // 16

def two_sums(x):                               # one pass, whole numbers, rounded only at the end
    s1 = sum(x)
    s2 = sum(v * v for v in x)
    return (16 * s2 - s1 * s1 + 128) // 256

def short_squares(x):                          # the same, but each square loses its lowest 4 bits
    s1 = sum(x)
    s2 = sum((v * v) // 16 * 16 for v in x)
    return max(0, (16 * s2 - s1 * s1 + 128) // 256)

random.seed(1)
blocks = []
for n in range(20000):
    middle, width = random.randint(0, 255), random.choice([1, 4, 20, 255])
    blocks.append([min(255, max(0, middle + random.randint(-width, width))) for i in range(16)])
print('largest error in %d blocks' % len(blocks))
for f in (rounded_mean, two_sums, short_squares):
    print('  %-14s %6.2f' % (f.__name__, max(abs(f(x) - exact(x)) for x in blocks)))
print('largest s1: %d, largest s2: %d' % (16 * 255, 16 * 255 ** 2))
