"""Writes weight_rom4.sv: the same weights as weight_rom.sv, but four lines at once.
    python labs/18_faster/make_rom4.py > labs/18_faster/weight_rom4.sv"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '17_reader'))
import model
net = model.load()
bias = sum((b & 255) << (8 * d) for d, b in enumerate(net['bias']))
print("""// Written by make_rom4.py. The weights for four values at once: 4 x 10 signed numbers of 4 bits.
module weight_rom4 (
  input  logic [5:0]   n,
  output logic [159:0] w,
  output logic [79:0]  bias
);
  assign bias = 80'h%020x;
  always_comb
    case (n)""" % bias)
for n in range(36):
    print("      6'd%d: w = 160'h%040x;" % (n, sum((v & 15) << (4 * i) for i, v in enumerate(net['weight'][40 * n:40 * n + 40]))))
print("""      default: w = 'x;
    endcase
endmodule""")
