// The sum of the differences |a - b| of 16 pairs of pixels. It is correct, but too slow.
module sad (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [7:0]  a [16], b [16],
  output logic        out_valid,
  output logic [11:0] sum
);
  logic [7:0]  a1 [16], b1 [16];
  logic        valid1;
  logic [11:0] s;

  always_comb begin
    s = 0;
    for (int i = 0; i < 16; i++)
      s += (a1[i] > b1[i]) ? a1[i] - b1[i] : b1[i] - a1[i];
  end

  always_ff @(posedge clk) begin
    a1  <= a;
    b1  <= b;
    sum <= s;
    if (!rst_n) {valid1, out_valid} <= 0;
    else        {valid1, out_valid} <= {in_valid, valid1};
  end
endmodule
