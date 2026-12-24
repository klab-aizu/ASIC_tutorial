// y = a + b or c + d. Two adders compute both, one multiplexer chooses the result.
module add_then_pick (
  input  logic [7:0] a, b, c, d,
  input  logic       sel,
  output logic [8:0] y
);
  logic [8:0] s, t;
  assign s = a + b;
  assign t = c + d;
  assign y = sel ? t : s;
endmodule
