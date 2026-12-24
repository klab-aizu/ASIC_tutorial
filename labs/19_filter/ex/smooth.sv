// Exercise 3: a filter with fixed coefficients that smooths a line of pixels, without any multiplier.
// y[n] = (x[n] + 4*x[n-1] + 6*x[n-2] + 4*x[n-3] + x[n-4] + 8) / 16, everything unsigned.
// A new pixel can come in every cycle. Before the first pixel, all old pixels are 0. The latency is free.
// budget: 4000 um2, 4 ns, limit 4 ns
module smooth (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] x,
  output logic       out_valid,
  output logic [7:0] y
);
  assign out_valid = 0;   // TODO
  assign y         = 0;
endmodule
