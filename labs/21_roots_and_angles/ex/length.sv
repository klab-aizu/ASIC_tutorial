// Exercise 3: the length of an arrow, sqrt(x*x + y*y), with CORDIC.
// The result may be wrong by 1. in_ready and out_valid work as in cordic.sv.
// budget: 5000 um2, 10 ns, limit 10 ns
module length (
  input  logic              clk, rst_n,
  input  logic              in_valid,
  output logic              in_ready,
  input  logic signed [9:0] x, y,        // -511 to 511
  output logic              out_valid,
  output logic [9:0]        len
);
  assign in_ready  = 0;   // TODO
  assign out_valid = 0;
  assign len       = 0;
endmodule
