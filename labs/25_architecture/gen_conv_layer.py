"""Three digits: the pixels, and what the first layer must give out."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '24_network'))
import model
net = model.load()
for _, pixels in model.digits()[:3]: print(' '.join('%d' % v for v in pixels + model.run(net, pixels)[0]))
