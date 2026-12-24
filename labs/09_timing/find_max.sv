// Find the largest of 16 numbers, and its place. Everything between two registers.
module find_max (
  input  logic        clk,
  input  logic [15:0] x [16],
  output logic [15:0] best,
  output logic [3:0]  place
);
  logic [15:0] x1 [16], b;
  logic [3:0]  p;

  always_comb begin
    b = x1[0];
    p = 0;
    for (int i = 1; i < 16; i++)
      if (x1[i] > b) begin
        b = x1[i];
        p = i;
      end
  end

  always_ff @(posedge clk) begin
    x1    <= x;
    best  <= b;
    place <= p;
  end
endmodule
