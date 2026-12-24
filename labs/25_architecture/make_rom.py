"""Session 25: writes the numbers of the network as SystemVerilog, from labs/24_network/weights.txt:
    python labs/25_architecture/make_rom.py         kernels.sv and weight_rom.sv in this folder
    python labs/25_architecture/make_rom.py small   the version with smaller numbers, for session 27"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '24_network'))
import model
version = 'small' if 'small' in sys.argv else 'full'
net = model.load(version)
folder, end, kb, bb = (HERE, '', 8, 14) if version == 'full' else (os.path.join(HERE, '..', '27_improve'), '_small', 5, 7)
bits = lambda v, n: format(v & (2 ** n - 1), '0%db' % n)           # as a two's complement number
hexa = lambda values, n: "%d'h%0*x" % (n * len(values), (n * len(values) + 3) // 4, int(''.join(bits(v, n) for v in reversed(values)), 2))
def write(name, lines):
    with open(os.path.join(folder, name + end + '.sv'), 'w') as f: f.write('\n'.join(lines).replace('@', name + end) + '\n')

write('kernels', ['// Written by make_rom.py. The four kernels: nine signed numbers of %d bits, top left in the lowest bits.' % kb,
    'module @ (', '  input  logic [1:0]  k,', '  output logic [%d:0] kernel,' % (9 * kb - 1), '  output logic signed [%d:0] bias' % (bb - 1), ');',
    '  always_comb', '    case (k)'] +
    ["      %s: begin kernel = %s;  bias = %d; end" % ('default' if k == 3 else "2'd%d" % k, hexa(net['kernel'][9*k:9*k+9], kb), net['kernel_bias'][k]) for k in range(4)] +
    ['    endcase', 'endmodule'])
write('weight_rom', ['// Written by make_rom.py. For each of the 144 values from the pooling: ten signed weights of 4 bits,',
    '// digit 0 in the lowest bits. The ten numbers in bias (8 bits, signed) are the start values of the scores.',
    'module @ (', '  input  logic [7:0]  n,', '  output logic [39:0] w,', '  output logic [79:0] bias', ');',
    '  assign bias = %s;' % hexa(net['bias'], 8), '  always_comb', '    case (n)'] +
    ["      8'd%d: w = %s;" % (n, hexa(net['weight'][10*n:10*n+10], 4)) for n in range(144)] +
    ["      default: w = 'x;", '    endcase', 'endmodule'])
