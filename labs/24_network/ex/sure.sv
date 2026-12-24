// Exercise 3: like argmax, and it also says if the best score is ahead of the second best one by at least margin.
// budget: 2900 um2, 10 ns, limit 10 ns
module sure (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  input  logic signed [16:0] score,
  input  logic        [15:0] margin,
  output logic               out_valid,
  output logic        [3:0]  digit,
  output logic               is_sure
);
  assign out_valid = 0;   // TODO
  assign digit     = 0;
  assign is_sure   = 0;
endmodule
