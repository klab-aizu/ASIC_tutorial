// Written by make_rom.py. The four kernels: nine signed numbers of 5 bits, top left in the lowest bits.
module kernels_small (
  input  logic [1:0]  k,
  output logic [44:0] kernel,
  output logic signed [6:0] bias
);
  always_comb
    case (k)
      2'd0: begin kernel = 45'h158d004124c6;  bias = 13; end
      2'd1: begin kernel = 45'h1811ae13e0a6;  bias = 0; end
      2'd2: begin kernel = 45'h04100e91dba6;  bias = 0; end
      default: begin kernel = 45'h1b408a8c1b56;  bias = -31; end
    endcase
endmodule
