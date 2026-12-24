// After somebody was served, everybody else goes first.
// The grant counts in every cycle in which it is given.
module round_robin #(parameter N = 4) (
  input  logic         clk, rst_n,
  input  logic [N-1:0] req,
  output logic [N-1:0] grant
);
  logic [N-1:0] mask;                     // 1 for all numbers above the last winner
  logic [N-1:0] high, first_high, first_any;

  assign high       = req & mask;
  assign first_high = high & (~high + 1);
  assign first_any  = req & (~req + 1);
  assign grant      = (high != 0) ? first_high : first_any;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)          mask <= 0;
    else if (grant != 0) mask <= ~(grant | (grant - 1));     // the winner and all below it get 0
endmodule
