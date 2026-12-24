// The same as delay, but with a reset for every flip-flop.
module delay_rst #(
  parameter N = 32
) (
  input  logic clk, rst_n,
  input  logic d,
  output logic q
);
  logic [N-1:0] line;

  always_ff @(posedge clk)
    if (!rst_n) line <= 0;
    else        line <= {line[N-2:0], d};

  assign q = line[N-1];
endmodule
