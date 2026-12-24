"""Trains the network of session 24 and writes weights.txt and digits.txt. You don't have to run it: both files are here.
It needs Python 3 with numpy, and the four files of the MNIST data set (search for train-images-idx3-ubyte.gz):
    python3 labs/24_network/train.py FOLDER_WITH_THE_FILES
MNIST: handwritten digits, collected by Y. LeCun, C. Cortes and C. Burges. It takes about one minute."""
import gzip, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
SEED, ROUNDS, K = 3, 10, 4                                       # K = number of kernels

def pictures(name):                                              # 28 x 28 pixels, we take the average of each 2 x 2
    a = np.frombuffer(gzip.open(os.path.join(sys.argv[1], name + '-images-idx3-ubyte.gz')).read(), np.uint8, offset=16)
    a = a.reshape(-1, 28, 28).astype(int)
    return (a[:, ::2, ::2] + a[:, 1::2, ::2] + a[:, ::2, 1::2] + a[:, 1::2, 1::2]) // 4
def labels(name):
    return np.frombuffer(gzip.open(os.path.join(sys.argv[1], name + '-labels-idx1-ubyte.gz')).read(), np.uint8, offset=8).astype(int)

X, Y, test_x, test_y = pictures('train'), labels('train'), pictures('t10k'), labels('t10k')
check_x, check_y, X, Y = X[55000:], Y[55000:], X[:55000], Y[:55000]        # 5000 pictures to compare our choices

# ---- the network with real numbers
rng = np.random.RandomState(SEED)
place = np.array([[(y + r) * 14 + x + c for r in range(3) for c in range(3)] for y in range(12) for x in range(12)])
def windows(x): return x.reshape(len(x), 196)[:, place].astype(np.float32)               # picture, window, 9 pixels
def pairs(a): return a.reshape(len(a), 6, 2, 6, 2, K).transpose(0, 1, 3, 5, 2, 4).reshape(len(a), 144, 4)     # for the pooling
kernel, kernel_bias = (rng.randn(9, K) * .3 + .05).astype(np.float32), np.zeros(K, np.float32)
weight, bias = (rng.randn(144, 10) * .05).astype(np.float32), np.zeros(10, np.float32)

def layers(x):
    w = windows(x) / 255
    a = np.maximum(w @ kernel + kernel_bias, 0)
    return w, a, pairs(a).max(2)
def how_good(f, x, y): return 100 * np.mean([(f(x[i:i+1000]).argmax(1) == y[i:i+1000]).mean() for i in range(0, len(x), 1000)])

def slopes(x, y):                                                # in which direction does each weight make the error smaller?
    n = len(x); w, a, m = layers(x); s = m @ weight + bias
    e = np.exp(s - s.max(1, keepdims=True)); e /= e.sum(1, keepdims=True); e[np.arange(n), y] -= 1; e /= n
    back = np.zeros((n, 144, 4), np.float32)
    np.put_along_axis(back, pairs(a).argmax(2)[:, :, None], (e @ weight.T)[:, :, None], 2)
    back = back.reshape(n, 6, 6, K, 2, 2).transpose(0, 1, 4, 2, 5, 3).reshape(n, 144, K) * (a > 0)
    return [np.tensordot(w, back, ((0, 1), (0, 1))), back.sum((0, 1)), m.T @ e, e.sum(0)]

numbers = [kernel, kernel_bias, weight, bias]; mean = [0] * 4; square = [0] * 4; step = 0
for r in range(ROUNDS):
    order = rng.permutation(len(X)); rate = .004 * (1 - r / ROUNDS) + .0002
    for i in range(0, len(X), 100):
        step += 1
        for j, g in enumerate(slopes(X[order[i:i+100]], Y[order[i:i+100]])):              # the method is called Adam
            mean[j] = .9 * mean[j] + .1 * g; square[j] = .999 * square[j] + .001 * g ** 2
            numbers[j] -= rate * (mean[j] / (1 - .9 ** step)) / (np.sqrt(square[j] / (1 - .999 ** step)) + 1e-8)
        np.clip(weight, -1, 1, out=weight)
    print('round %2d: %.2f%%' % (r + 1, how_good(lambda x: layers(x)[2] @ weight + bias, check_x, check_y)))

# ---- the same network with whole numbers
def whole(kernel_bits, weight_bits, pixel_bits, value_bits):
    cut, top = 8 - pixel_bits, 2 ** value_bits - 1
    ks = (2 ** (kernel_bits - 1) - 1) / abs(kernel).max(); white = 255 / 2 ** cut
    k, kb = np.rint(kernel * ks).astype(int), np.rint(kernel_bias * ks * white).astype(int)
    c = windows(X[:3000] >> cut) @ k + kb                        # choose the shift: nearly all values must fit
    shift = max(0, int(np.ceil(np.log2(np.percentile(c[c > 0], 99.8) / top) - .2)))
    ws = (2 ** (weight_bits - 1) - 1) / abs(weight).max()
    w, b = np.rint(weight * ws).astype(int), np.rint(bias * ws * ks * white / 2 ** shift).astype(int)
    def f(x): return pairs(np.clip((windows(x >> cut).astype(int) @ k + kb) >> shift, 0, top)).max(2) @ w + b
    return f, dict(shift=[shift], pixel_bits=[pixel_bits], value_bits=[value_bits], kernel=k.T.ravel(), kernel_bias=kb, weight=w.ravel(), bias=b)

real = lambda x: layers(x)[2] @ weight + bias
print('bits of kernel, weight, pixel, value       5000 pictures   test set'); print('real numbers %43.2f%% %9.2f%%' % (how_good(real, check_x, check_y), how_good(real, test_x, test_y)))
for bits in ((8, 8, 8, 8), (8, 6, 8, 8), (8, 5, 8, 8), (8, 4, 8, 8), (8, 3, 8, 8), (8, 2, 8, 8), (4, 4, 8, 8), (5, 4, 4, 4), (5, 4, 2, 4), (5, 4, 1, 4)):
    f, _ = whole(*bits); print('%6d %6d %6d %6d %28.2f%% %9.2f%%' % (bits + (how_good(f, check_x, check_y), how_good(f, test_x, test_y))))
with open(os.path.join(HERE, 'weights.txt'), 'w', newline='\n') as f:
    for name, bits in (('full', (8, 4, 8, 8)), ('small', (5, 4, 4, 4))):
        for key, v in whole(*bits)[1].items(): f.write('%s %s %s\n' % (name, key, ' '.join('%d' % n for n in v)))
with open(os.path.join(HERE, 'digits.txt'), 'w', newline='\n') as f:                      # the first 200 of the test set
    for x, y in zip(test_x[:200], test_y): f.write('%d %s\n' % (y, ' '.join('%d' % v for v in x.ravel())))
