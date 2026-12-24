// Exercise 2: q = a / b and r = a % b, one bit of q in each cycle.
// b is never 0. in_ready and out_valid work as in sqrt.sv.
// budget: 2000 um2, 10 ns, limit 10 ns
module divide (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] a,
  input  logic [7:0]  b,
  output logic        out_valid,
  output logic [15:0] q,
  output logic [7:0]  r
);
  assign in_ready  = 0;   // TODO
  assign out_valid = 0;
  assign q         = 0;
  assign r         = 0;
endmodule
