// total = the sum of (a - b) * c. clear starts a new sum with the current a, b and c.
// The result comes after 4 cycles. Everything must fit into one DSP.
module diff_mac (
  input  logic               clk, rst_n,
  input  logic               clear,
  input  logic signed [15:0] a, b, c,
  output logic signed [47:0] total
);
  // your code
endmodule
