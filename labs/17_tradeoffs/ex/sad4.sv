// Exercise 2: the sum of four absolute differences, |a0-b0| + |a1-b1| + |a2-b2| + |a3-b3|.
// a and b hold four numbers with 8 bits each. a0 is a[7:0], a3 is a[31:24].
// The sender keeps in_valid, a and b until in_ready is 1. One result in at most 4 cycles is enough.
// out_valid is 1 for one cycle for each result.
// budget: 1700 um2, 10 ns, limit 10 ns
module sad4 (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [31:0] a, b,
  output logic        out_valid,
  output logic [9:0]  sum
);
  assign in_ready  = 0;   // TODO
  assign out_valid = 0;
  assign sum       = 0;
endmodule
