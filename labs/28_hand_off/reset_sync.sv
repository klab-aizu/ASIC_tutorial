// The reset starts at once, also without a clock. It ends in the middle of a clock cycle,
// so that all flip-flops have half a cycle until the next rising edge.
module reset_sync (
  input  logic clk, rst_n_in,
  output logic rst_n
);
  logic first, second;
  always_ff @(posedge clk or negedge rst_n_in)
    if (!rst_n_in) {second, first} <= 2'b00;
    else           {second, first} <= {first, 1'b1};

  always_ff @(negedge clk or negedge rst_n_in)   // the falling edge
    if (!rst_n_in) rst_n <= 0;
    else           rst_n <= second;
endmodule
