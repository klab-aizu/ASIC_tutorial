// The same function with one multiplier. It needs two cycles for each x.
// power: tb_poly/shared
module poly_shared (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  x, a, b, c,
  output logic        out_valid,
  output logic [23:0] y
);
  logic        first, second;           // which of the two steps is running
  logic [7:0]  xr, ar, br, cr;
  logic [15:0] factor;
  logic [23:0] result;
  assign in_ready = !first;             // a new x may come during the second step

  assign factor = first ? 16'(ar) : y[15:0];
  assign result = factor * xr + 24'(first ? br : cr);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, second, first} <= 0;
    else        {out_valid, second, first} <= {second, first, in_valid && in_ready};

  always_ff @(posedge clk) begin
    if (in_valid && in_ready) {xr, ar, br, cr} <= {x, a, b, c};
    if (first || second)      y <= result;
  end
endmodule
