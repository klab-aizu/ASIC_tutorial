// The same network as digit, but it takes a pixel in each cycle and never has to stop: 196 cycles for a picture.
module digit_fast (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [3:0] result
);
  logic               w_valid, c_valid, p_valid, s_valid;
  logic [71:0]        win;
  logic [3:0][7:0]    c_data, p_data;         // four channels at the same time
  logic signed [9:0][16:0] score;             // ten sums at the same time

  window3    window (.clk, .rst_n, .in_valid, .pixel, .out_valid(w_valid), .win);
  conv_four  conv   (.clk, .rst_n, .in_valid(w_valid), .win, .out_valid(c_valid), .out(c_data));
  pool_four  pool   (.clk, .rst_n, .in_valid(c_valid), .value(c_data), .out_valid(p_valid), .out(p_data));
  dense_four full   (.clk, .rst_n, .in_valid(p_valid), .x(p_data), .out_valid(s_valid), .score);
  argmax_ten pick   (.clk, .rst_n, .in_valid(s_valid), .score, .out_valid, .digit(result));
endmodule
