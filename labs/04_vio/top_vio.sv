module top_vio (
  output logic led
);
  logic clk, rst_n;
  logic btn;
  logic [3:0] step;
  logic [7:0] total;

  ps_wrapper ps (
    .pl_clk0_0    (clk),
    .pl_resetn0_0 (rst_n)
  );

  blink blink (.clk, .rst_n, .led);
  press press (.clk, .rst_n, .btn, .step, .total);

  // Vivado makes this module. probe_in goes to the screen, probe_out comes from the mouse.
  vio_0 vio (
    .clk        (clk),
    .probe_in0  (total),
    .probe_in1  (led),
    .probe_out0 (btn),
    .probe_out1 (step)
  );
endmodule
