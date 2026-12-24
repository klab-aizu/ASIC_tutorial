// The output is the input from N cycles ago.
module delay #(
  parameter N = 32
) (
  input  logic clk,
  input  logic d,
  output logic q
);
  logic [N-1:0] line;

  always_ff @(posedge clk)
    line <= {line[N-2:0], d};

  assign q = line[N-1];
endmodule
