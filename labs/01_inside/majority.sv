// 1 if at least two of the three inputs are 1
module majority (
  input  logic a, b, c,
  output logic y
);
  assign y = (a & b) | (a & c) | (b & c);
endmodule
