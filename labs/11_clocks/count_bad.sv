// A counter in clk_a, read in clk_b. Don't do this: the 8 bits don't arrive together.
module count_bad (
  input  logic       clk_a, clk_b,
  output logic [7:0] count_b
);
  logic [7:0] count_a = 0, arrived;

  wires u_wires (.d(count_a), .q(arrived));

  always_ff @(posedge clk_a) count_a <= count_a + 1;
  always_ff @(posedge clk_b) count_b <= arrived;
endmodule
