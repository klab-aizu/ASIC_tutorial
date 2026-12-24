"""Eight digits: the 144 values after the pooling, and the ten scores."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '24_network'))
import model
net = model.load()
for _, pixels in model.digits()[:8]:
    _, pool, score = model.run(net, pixels)
    print(' '.join('%d' % v for v in pool + score))
