// Exercise 3: a noisy signal. clean becomes 1 when the last three samples of noisy were 1,
// and 0 when the last three samples were 0. Otherwise it keeps its value.
// After the reset, clean is 0, and the samples before the reset count as 0.
// clean is the output of a flip-flop: it changes at the clock edge that takes the third sample.
module three_ones (
  input  logic clk,
  input  logic rst_n,
  input  logic noisy,
  output logic clean
);
  assign clean = 0;   // TODO
endmodule
