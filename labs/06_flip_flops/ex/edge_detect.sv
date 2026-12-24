// Exercise 2: rise is 1 for one clock cycle whenever button goes from 0 to 1.
// It may come right after the change, in the same cycle.
module edge_detect (
  input  logic clk,
  input  logic rst_n,
  input  logic button,
  output logic rise
);
  assign rise = button;   // TODO: this stays 1 as long as the button is pressed
endmodule
