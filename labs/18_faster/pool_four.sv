// Max pooling, 12 x 12 to 6 x 6, for four channels at the same time
module pool_four (
  input  logic            clk, rst_n,
  input  logic            in_valid,
  input  logic [3:0][7:0] value,
  output logic            out_valid,
  output logic [3:0][7:0] out
);
  logic [3:0][7:0] best [6];                  // the larger one of each pair in the upper line
  logic [3:0][7:0] left, pair, above;
  logic [3:0]      x;                         // column, 0 to 11
  logic            lower;

  assign above = best[x[3:1]];
  always_comb
    for (int k = 0; k < 4; k++) pair[k] = (left[k] > value[k]) ? left[k] : value[k];

  always_ff @(posedge clk)
    if (in_valid) begin
      if (!x[0])       left <= value;
      else if (!lower) best[x[3:1]] <= pair;
      else for (int k = 0; k < 4; k++) out[k] <= (above[k] > pair[k]) ? above[k] : pair[k];
    end

  always_ff @(posedge clk)
    if (!rst_n) begin
      x         <= 0;
      lower     <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= in_valid && lower && x[0];
      if (in_valid) begin
        x <= (x == 11) ? 0 : x + 1;
        if (x == 11) lower <= !lower;
      end
    end
endmodule
