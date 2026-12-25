// Exercise 3: a smooth value that follows x slowly.
// y = y + (x - y) / 8 for each new sample. This version loses the fractions. Repair it.
module leaky (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] x,
  output logic [7:0] y
);
  logic signed [8:0] diff;
  assign diff = x - y;
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)        y <= 0;
    else if (in_valid) y <= $signed({1'b0, y}) + diff / 8;      // TODO (the 0 in front makes y a signed number, see session 4)
endmodule
