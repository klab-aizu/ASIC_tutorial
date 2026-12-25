"""Session 17: the digit reader in whole numbers, exactly as the hardware will do it.
    python labs/17_reader/model.py             reads all 200 digits
    python labs/17_reader/model.py 7           shows digit number 7 and what the network thinks about it
    python labs/17_reader/model.py my.txt      the same for your own picture, 14 lines with 14 characters
A word "small" at the end takes the version with smaller numbers (session 27 of the RTL course)."""
from __future__ import division, print_function
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))

def load(version='full'):
    net = {}
    for line in open(os.path.join(HERE, 'weights.txt')):
        word = line.split()
        if word[0] == version: net[word[1]] = [int(v) for v in word[2:]]
    return net

def digits():                                        # a list of (right answer, 196 pixels)
    lines = [[int(v) for v in line.split()] for line in open(os.path.join(HERE, 'digits.txt'))]
    return [(v[0], v[1:]) for v in lines]

SHADES = ' .:-=+*#%@'
def draw(pixels):
    for y in range(14): print('   ' + ''.join(2 * SHADES[pixels[14 * y + x] * 10 // 256] for x in range(14)))
def read_drawing(name):
    lines = [(line.rstrip('\r\n') + 14 * ' ')[:14] for line in open(name)] + 14 * [14 * ' ']
    return [0 if c in ' .' else 255 for line in lines[:14] for c in line]

def run(net, pixels):                                # returns the results of all three layers
    shift, top = net['shift'][0], 2 ** net['value_bits'][0] - 1
    p = [v >> (8 - net['pixel_bits'][0]) for v in pixels]
    conv = []                                        # 12 x 12 windows, 4 values for each
    for y in range(12):
        for x in range(12):
            for k in range(4):
                s = net['kernel_bias'][k]
                for r in range(3):
                    for c in range(3): s += net['kernel'][9 * k + 3 * r + c] * p[14 * (y + r) + x + c]
                conv.append(min(top, max(0, s >> shift)))
    pool = []                                        # 6 x 6 places, 4 values for each
    for y in range(0, 12, 2):
        for x in range(0, 12, 2):
            for k in range(4):
                pool.append(max(conv[4 * (12 * (y + r) + x + c) + k] for r in (0, 1) for c in (0, 1)))
    score = list(net['bias'])
    for n in range(144):
        for d in range(10): score[d] += net['weight'][10 * n + d] * pool[n]
    return conv, pool, score

if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != 'small']
    net = load('small' if 'small' in sys.argv else 'full')
    if args:
        answer, pixels = digits()[int(args[0])] if args[0].isdigit() else ('?', read_drawing(args[0]))
        draw(pixels)
        score = run(net, pixels)[2]
        for d in range(10): print('   score of %d: %7d%s' % (d, score[d], '   <- the largest' if d == score.index(max(score)) else ''))
        print('right answer: %s' % answer)
    else:
        wrong = []
        for n, (answer, pixels) in enumerate(digits()):
            score = run(net, pixels)[2]
            if score.index(max(score)) != answer: wrong.append(n)
        print('%d of 200 digits are right, wrong: %s' % (200 - len(wrong), ' '.join('number %d' % n for n in wrong)))
        w, b = net['weight'], net['bias']; top = 2 ** net['value_bits'][0] - 1
        most = max(b[d] + top * sum(max(0, w[10 * n + d]) for n in range(144)) for d in range(10))
        least = min(b[d] + top * sum(min(0, w[10 * n + d]) for n in range(144)) for d in range(10))
        print('a score is always between %d and %d' % (least, most))
