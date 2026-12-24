// y = 0.7071 * x in fixed point. F is the number of bits after the binary point.
module scale #(parameter F = 8) (
  input  logic signed [15:0] x,
  output logic signed [15:0] y
);
  localparam logic signed [F:0] K = $rtoi(0.70710678 * (1 << F) + 0.5);   // the constant as an integer
  logic signed [16+F:0] p;

  assign p = x * K + (1 << (F - 1));    // add one half, so that the shift rounds
  assign y = p >>> F;
endmodule
