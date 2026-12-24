"""Writes pictures.txt for the testbenches: 200 lines with 196 pixels and the answer of the model.
    python labs/17_reader/gen_pictures.py"""
import os, model
net = model.load()
with open(os.path.join(model.HERE, 'pictures.txt'), 'w', newline='\n') as f:
    for answer, pixels in model.digits():
        score = model.run(net, pixels)[2]
        f.write(' '.join('%02x' % v for v in pixels + [score.index(max(score))]) + '\n')
