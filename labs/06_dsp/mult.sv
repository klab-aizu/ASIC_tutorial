// Multiply two signed numbers. The result comes after 2 cycles.
module mult #(
  parameter W = 18
) (
  input  logic                  clk,
  input  logic signed [W-1:0]   a, b,
  output logic signed [2*W-1:0] p
);
  logic signed [W-1:0] a1, b1;

  always_ff @(posedge clk) begin
    a1 <= a;
    b1 <= b;
    p  <= a1 * b1;
  end
endmodule
