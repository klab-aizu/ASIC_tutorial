// The same as mult, with one more register after the multiplication. The result comes after 3 cycles.
module mult3 #(
  parameter W = 18
) (
  input  logic                  clk,
  input  logic signed [W-1:0]   a, b,
  output logic signed [2*W-1:0] p
);
  logic signed [W-1:0]   a1, b1;
  logic signed [2*W-1:0] m;

  always_ff @(posedge clk) begin
    a1 <= a;
    b1 <= b;
    m  <= a1 * b1;
    p  <= m;
  end
endmodule
