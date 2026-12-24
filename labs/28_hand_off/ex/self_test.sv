// Exercise 3: the chip tests itself. Send four pictures of made-up pixels to the digit reader and check the four results.
// budget: 2800 um2, 10 ns, limit 10 ns
module self_test #(parameter logic [15:0] EXPECT = 16'h0000) (
  input  logic       clk, rst_n,
  input  logic       start,
  output logic       in_valid,           // to the digit reader
  input  logic       in_ready,
  output logic [7:0] pixel,
  input  logic       out_valid,          // from the digit reader
  input  logic [3:0] result,
  output logic       done, ok
);
  assign in_valid = 0;    // TODO
  assign pixel    = 0;
  assign done     = 0;
  assign ok       = 0;
endmodule
