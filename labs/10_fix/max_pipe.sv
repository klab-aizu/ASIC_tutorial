// The tree with a register after each round.
module max_pipe (
  input  logic        clk,
  input  logic [15:0] x [16],
  output logic [15:0] best,
  output logic [3:0]  place
);
  // round r has 16 >> r numbers
  logic [15:0] v [5][16];
  logic [3:0]  p [5][16];

  always_ff @(posedge clk) begin
    for (int i = 0; i < 16; i++) begin
      v[0][i] <= x[i];
      p[0][i] <= i;
    end
    for (int r = 0; r < 4; r++)
      for (int i = 0; i < (8 >> r); i++)
        if (v[r][2*i+1] > v[r][2*i]) begin v[r+1][i] <= v[r][2*i+1]; p[r+1][i] <= p[r][2*i+1]; end
        else                         begin v[r+1][i] <= v[r][2*i];   p[r+1][i] <= p[r][2*i];   end
  end

  assign best  = v[4][0];
  assign place = p[4][0];
endmodule
