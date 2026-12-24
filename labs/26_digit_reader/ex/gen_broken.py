"""For each of the 200 digits: the right answer, the pixels, and what each layer must give out."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '24_network'))
import model
net = model.load()
for answer, pixels in model.digits():
    conv, pool, score = model.run(net, pixels)
    print(' '.join('%d' % v for v in [answer] + pixels + conv + pool + score + [score.index(max(score))]))
