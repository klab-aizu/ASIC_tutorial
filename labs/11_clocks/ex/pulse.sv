// in_a is 1 for one cycle of clk_a. Then out_b must be 1 for exactly one cycle of clk_b.
// clk_b can be faster or much slower than clk_a.
module pulse (
  input  logic clk_a, clk_b,
  input  logic in_a,
  output logic out_b
);
  // your code. You can use the module sync.
  assign out_b = 0;
endmodule
