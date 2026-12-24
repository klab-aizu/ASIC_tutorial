// Exercise 1: give every output the smallest width that can never overflow.
// Change only the numbers in the brackets.
module widths (
  input  logic        [7:0] a, b, c, d,      // 0 to 255
  input  logic signed [7:0] s, t,            // -128 to 127
  output logic        [0:0] sum4,            // a + b + c + d
  output logic        [0:0] prod,            // a * b
  output logic        [0:0] mac,             // a * b + c * d
  output logic signed [0:0] diff,            // a - b
  output logic signed [0:0] sprod            // s * t
);
  assign sum4  = a + b + c + d;
  assign prod  = a * b;
  assign mac   = a * b + c * d;
  assign diff  = a - b;
  assign sprod = s * t;
endmodule
