// Exercise 2: max pooling, 12 x 12 windows to 6 x 6. Each window has four values, one after the other, for four channels.
// budget: 9500 um2, 10 ns, limit 10 ns
module pool4 (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] value,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [7:0] out
);
  assign in_ready  = 1;   // TODO
  assign out_valid = 0;
  assign out       = 0;
endmodule
