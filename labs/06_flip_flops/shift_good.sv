// Three registers in a row, written with <=
module shift_good (
  input  logic       clk,
  input  logic [7:0] in,
  output logic [7:0] a, b, c
);
  always_ff @(posedge clk) begin
    a <= in;
    b <= a;
    c <= b;
  end
endmodule
