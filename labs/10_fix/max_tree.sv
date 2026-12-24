// The same as find_max, but as a tree: 16 numbers, then the 8 winners, then 4, 2 and 1.
module max_tree (
  input  logic        clk,
  input  logic [15:0] x [16],
  output logic [15:0] best,
  output logic [3:0]  place
);
  // round r has 16 >> r numbers
  logic [15:0] v [5][16];
  logic [3:0]  p [5][16];

  always_ff @(posedge clk)
    for (int i = 0; i < 16; i++) v[0][i] <= x[i];

  always_comb begin
    for (int i = 0; i < 16; i++) p[0][i] = i;
    for (int r = 0; r < 4; r++)
      for (int i = 0; i < (8 >> r); i++)
        if (v[r][2*i+1] > v[r][2*i]) begin v[r+1][i] = v[r][2*i+1]; p[r+1][i] = p[r][2*i+1]; end
        else                         begin v[r+1][i] = v[r][2*i];   p[r+1][i] = p[r][2*i];   end
  end

  always_ff @(posedge clk) begin
    best  <= v[4][0];
    place <= p[4][0];
  end
endmodule
