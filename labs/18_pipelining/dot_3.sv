// power: tb_dot/d3
// The same with the multipliers cut in two: b = 16 * high half + low half
module dot_3 (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [7:0]  a, b, c, d,
  output logic        out_valid,
  output logic [16:0] y
);
  logic        v0, v1, v2;
  logic [7:0]  a0, b0, c0, d0;
  logic [11:0] pl1, ph1, ql1, qh1;
  logic [15:0] p2, q2;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, v2, v1, v0} <= 0;
    else        {out_valid, v2, v1, v0} <= {v2, v1, v0, in_valid};

  always_ff @(posedge clk) begin
    {a0, b0, c0, d0} <= {a, b, c, d};
    pl1 <= a0 * b0[3:0];   ph1 <= a0 * b0[7:4];   // four smaller products
    ql1 <= c0 * d0[3:0];   qh1 <= c0 * d0[7:4];
    p2  <= pl1 + {ph1, 4'd0};
    q2  <= ql1 + {qh1, 4'd0};
    y   <= p2 + q2;
  end
endmodule
