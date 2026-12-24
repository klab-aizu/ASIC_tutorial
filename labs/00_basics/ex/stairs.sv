// The light on the stairs has two switches, one at the bottom and one at the top.
// The light is on when exactly one of the two switches is 1.
module stairs (
  input  logic bottom,
  input  logic top,
  output logic light
);
  assign light = 0;   // TODO: replace the 0 by the right expression
endmodule
