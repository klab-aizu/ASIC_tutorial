// Exercise 2: dim a lamp. In every period of 256 cycles, out is 1 for exactly duty cycles.
// The period starts right after the reset. duty = 0 is always off.
module pwm (
  input  logic       clk, rst_n,
  input  logic [7:0] duty,
  output logic       out
);
  assign out = 0;   // TODO
endmodule
