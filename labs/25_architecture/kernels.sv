// Written by make_rom.py. The four kernels: nine signed numbers of 8 bits, top left in the lowest bits.
module kernels (
  input  logic [1:0]  k,
  output logic [71:0] kernel,
  output logic signed [13:0] bias
);
  always_comb
    case (k)
      2'd0: begin kernel = 72'ha2819d03260e483431;  bias = 1811; end
      2'd1: begin kernel = 72'hbc1132b00c3cbd2d31;  bias = 35; end
      2'd2: begin kernel = 72'h2212ff3c4d1dade432;  bias = -44; end
      default: begin kernel = 72'hd844122a46bd33cca8;  bias = -4159; end
    endcase
endmodule
