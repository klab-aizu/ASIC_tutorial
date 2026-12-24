// Exercise 2: one LUT with a truth table that somebody has written by hand. What does it do?
module mystery (
  input  logic a, b, c, d,
  output logic y
);
  LUT4 #(.INIT(16'h8421)) lut (.I0(a), .I1(b), .I2(c), .I3(d), .O(y));
endmodule
