"""Writes answers.txt: for each of the 200 digits the result of the full model and of the small one.
    python labs/27_improve/make_answers.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '24_network'))
import model
nets = [model.load('full'), model.load('small')]
with open(os.path.join(HERE, 'answers.txt'), 'w') as f:
    for _, pixels in model.digits():
        scores = [model.run(net, pixels)[2] for net in nets]
        f.write(' '.join('%d' % s.index(max(s)) for s in scores) + '\n')
