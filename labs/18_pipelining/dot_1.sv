// power: tb_dot/d1
// y = a*b + c*d. All the logic is between two registers.
module dot_1 (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [7:0]  a, b, c, d,
  output logic        out_valid,
  output logic [16:0] y
);
  logic        v0;
  logic [7:0]  a0, b0, c0, d0;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, v0} <= 0;
    else        {out_valid, v0} <= {v0, in_valid};

  always_ff @(posedge clk) begin
    {a0, b0, c0, d0} <= {a, b, c, d};
    y <= a0 * b0 + c0 * d0;
  end
endmodule
