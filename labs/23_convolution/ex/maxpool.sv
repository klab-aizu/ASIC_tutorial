// Exercise 2: make an image half as wide and half as high. Each output is the largest of 2x2 pixels.
// W = width of the image, an even number. The pixels come line by line.
// budget: 3800 um2, 10 ns, limit 10 ns
module maxpool #(parameter W = 16) (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [7:0] out
);
  assign out_valid = 0;   // TODO
  assign out       = 0;
endmodule
