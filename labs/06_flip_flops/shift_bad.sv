// The same lines with = instead of <=
module shift_bad (
  input  logic       clk,
  input  logic [7:0] in,
  output logic [7:0] a, b, c
);
  always_ff @(posedge clk) begin
    a = in;
    b = a;
    c = b;
  end
endmodule
