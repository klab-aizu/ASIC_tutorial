// Everything that is on the chip: the processor system, which gives us the clock, and our circuit
module top (
  output logic led
);
  logic clk, rst_n;

  ps_wrapper ps (
    .pl_clk0_0    (clk),
    .pl_resetn0_0 (rst_n)
  );

  blink blink (.clk, .rst_n, .led);
endmodule
