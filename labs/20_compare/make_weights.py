"""Writes weights.h for reader.c.   python labs/20_compare/make_weights.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '17_reader'))
import model
net = model.load()
def table(kind, name, rows):
    body = ',\n'.join('  {' + ', '.join('%d' % v for v in row) + '}' for row in rows)
    return 'static const %s %s[%d][%d] = {\n%s\n};\n' % (kind, name, len(rows), len(rows[0]), body)
with open(os.path.join(HERE, 'weights.h'), 'w', newline='\n') as f:
    f.write('// Written by make_weights.py\n')
    f.write(table('int16_t', 'KERNEL', [net['kernel'][9 * k:9 * k + 9] for k in range(4)]))
    f.write(table('int32_t', 'KERNEL_BIAS', [net['kernel_bias']]))
    f.write(table('int16_t', 'WEIGHT', [net['weight'][d::10] for d in range(10)]))
    f.write(table('int32_t', 'BIAS', [net['bias']]))
