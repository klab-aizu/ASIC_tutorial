// Exercise 2: multiply two complex numbers with one multiplier.
// re = a*c - b*d,  im = a*d + b*c
// The sender keeps in_valid and a, b, c, d until in_ready is 1. At most 4 cycles for each result.
// budget: 4700 um2, 10 ns, limit 10 ns
module cmul (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  a, b, c, d,
  output logic               out_valid,
  output logic signed [16:0] re, im
);
  assign in_ready  = 0;   // TODO
  assign out_valid = 0;
  assign re        = 0;
  assign im        = 0;
endmodule
