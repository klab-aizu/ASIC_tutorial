// power: tb_dot/d2
// The same with a register behind the multipliers
module dot_2 (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [7:0]  a, b, c, d,
  output logic        out_valid,
  output logic [16:0] y
);
  logic        v0, v1;
  logic [7:0]  a0, b0, c0, d0;
  logic [15:0] p1, q1;                         // the number says in which stage a signal lives

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, v1, v0} <= 0;
    else        {out_valid, v1, v0} <= {v1, v0, in_valid};

  always_ff @(posedge clk) begin
    {a0, b0, c0, d0} <= {a, b, c, d};
    p1 <= a0 * b0;
    q1 <= c0 * d0;
    y  <= p1 + q1;
  end
endmodule
