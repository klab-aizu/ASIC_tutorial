// Max pooling for four channels, 12 x 12 windows to 6 x 6 (exercise 2 of session 25). B = number of bits of a value
module pool4 #(parameter B = 8) (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [B-1:0] value,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [B-1:0] out
);
  logic [B-1:0] best [0:23];               // 6 pairs with 4 channels: the larger one of each pair in the upper line
  logic [B-1:0] left [0:3];
  logic [B-1:0] pair, above;
  logic [1:0] c;                         // channel
  logic [3:0] x;                         // column, 0 to 11
  logic       lower, take, last;
  logic [4:0] place;

  assign in_ready = !out_valid || out_ready;
  assign take     = in_valid && in_ready;
  assign place    = {x[3:1], c};
  assign pair     = (left[c] > value) ? left[c] : value;
  assign above    = best[place];
  assign last     = (c == 3) && (x == 11);

  always_ff @(posedge clk)
    if (take) begin
      if (!x[0])       left[c] <= value;
      else if (!lower) best[place] <= pair;
      else             out <= (above > pair) ? above : pair;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {x, c}    <= 0;
      lower     <= 0;
      out_valid <= 0;
    end else begin
      if (in_ready) out_valid <= in_valid && lower && x[0];
      if (take) begin
        {x, c} <= last ? 0 : {x, c} + 1;
        if (last) lower <= !lower;
      end
    end
endmodule
