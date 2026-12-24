// A new number in each cycle that looks random.
module random #(
  parameter START = 1
) (
  input  logic        clk, rst_n,
  output logic [31:0] value
);
  logic [31:0] a, b, c;

  always_comb begin
    a = value ^ (value << 13);
    b = a     ^ (a >> 17);
    c = b     ^ (b << 5);
  end

  always_ff @(posedge clk)
    if (!rst_n) value <= START;
    else        value <= c;
endmodule
