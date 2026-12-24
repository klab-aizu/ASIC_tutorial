// y = a + b or c + d. Two multiplexers choose the numbers, one adder adds them.
module pick_then_add (
  input  logic [7:0] a, b, c, d,
  input  logic       sel,
  output logic [8:0] y
);
  logic [7:0] p, q;
  assign p = sel ? c : a;
  assign q = sel ? d : b;
  assign y = p + q;
endmodule
