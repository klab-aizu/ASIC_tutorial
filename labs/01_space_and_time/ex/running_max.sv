// Exercise 3: one number per clock cycle in. max is the largest one since start.
module running_max (
  input  logic       clk,
  input  logic       start,   // 1 together with the first number of a new series
  input  logic [7:0] x,
  output logic [7:0] max
);
  // TODO: replace these lines
  always_ff @(posedge clk)
    max <= 0;
endmodule
