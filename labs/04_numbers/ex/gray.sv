// Exercise 3: the brightness of a colour pixel, y = 0.299 r + 0.587 g + 0.114 b, rounded.
// The result may differ from the exact one by at most 1. White has to stay 255 and black 0.
// budget: 2000 um2, 10 ns, limit 10 ns
module gray (
  input  logic [7:0] r, g, b,
  output logic [7:0] y
);
  assign y = g;   // TODO
endmodule
