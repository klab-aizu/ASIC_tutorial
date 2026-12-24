module top_ila (
  output logic led                     // on after the first error
);
  logic clk, rst_n, error;
  logic [15:0] errors;

  ps_wrapper ps (
    .pl_clk0_0    (clk),
    .pl_resetn0_0 (rst_n)
  );

  traffic traffic (.clk, .rst_n, .error, .errors);

  assign led = (errors != 0);
endmodule
