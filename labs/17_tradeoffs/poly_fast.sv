// y = a*x*x + b*x + c, calculated as (a*x + b)*x + c in one cycle with two multipliers.
// A new x can come in every cycle.
// power: tb_poly/fast
module poly_fast (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  x, a, b, c,
  output logic        out_valid,        // 1 for one cycle for each result
  output logic [23:0] y
);
  logic       busy;
  logic [7:0] xr, ar, br, cr;           // a copy of the inputs
  assign in_ready = 1;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, busy} <= 0;
    else        {out_valid, busy} <= {busy, in_valid};

  always_ff @(posedge clk) begin
    if (in_valid) {xr, ar, br, cr} <= {x, a, b, c};
    if (busy)     y <= (ar * xr + 16'(br)) * xr + 24'(cr);
  end
endmodule
