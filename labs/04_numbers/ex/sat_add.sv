// Exercise 2: add two signed numbers. If the sum doesn't fit, give the largest (127)
// or the smallest (-128) number instead of wrapping around.
module sat_add (
  input  logic signed [7:0] a, b,
  output logic signed [7:0] y
);
  assign y = a + b;   // TODO: wraps around
endmodule
