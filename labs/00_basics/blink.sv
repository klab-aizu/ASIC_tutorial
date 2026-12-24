// The lamp changes at every rising edge of the clock.
module blink (
  input  logic clk,
  input  logic rst_n,        // 0: lamp off, 1: blink
  output logic lamp
);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) lamp <= 0;
    else        lamp <= ~lamp;
endmodule
