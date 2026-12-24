// One number per clock cycle in, the sum so far out. One adder, used again and again.
module sum4_time (
  input  logic       clk,
  input  logic       start,   // 1 together with the first number
  input  logic [7:0] x,
  output logic [9:0] sum
);
  always_ff @(posedge clk)
    if (start) sum <= x;
    else       sum <= sum + x;
endmodule
