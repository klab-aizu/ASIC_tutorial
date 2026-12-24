// Exercise 3: how strong is the edge in the middle of a 3x3 window?
// gx = (w2 + 2*w5 + w8) - (w0 + 2*w3 + w6),  gy = (w6 + 2*w7 + w8) - (w0 + 2*w1 + w2)
// out = |gx| + |gy|, but at most 255. w0 is in win[7:0], w8 in win[71:64].
// budget: 5000 um2, 5 ns, limit 5 ns
module sobel (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [71:0] win,
  output logic        out_valid,
  output logic [7:0]  out
);
  assign out_valid = 0;   // TODO
  assign out       = 0;
endmodule
