// The same additions and comparisons with signed and unsigned numbers.
module signs (
  input  logic signed [7:0] a,        // -128 to 127
  input  logic signed [7:0] b,
  input  logic        [7:0] u,        // 0 to 255
  output logic signed [8:0] good,     // a + b
  output logic signed [8:0] bad,      // a + u, one of them unsigned
  output logic signed [8:0] fixed,    // a + u, done correctly
  output logic signed [7:0] sra, srl  // a / 4 by shifting
);
  assign good  = a + b;
  assign bad   = a + u;
  assign fixed = a + $signed({1'b0, u});
  assign sra   = a >>> 2;
  assign srl   = a >> 2;
endmodule
