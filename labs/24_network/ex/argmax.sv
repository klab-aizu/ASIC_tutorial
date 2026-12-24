// Exercise 2: ten scores come one after the other, for digit 0 to 9. Which digit has the largest one?
// budget: 1300 um2, 10 ns, limit 10 ns
module argmax (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  input  logic signed [16:0] score,
  output logic               out_valid,
  output logic        [3:0]  digit
);
  assign out_valid = 0;   // TODO
  assign digit     = 0;
endmodule
