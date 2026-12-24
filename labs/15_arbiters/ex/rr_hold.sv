// Exercise 2: a round-robin arbiter for transfers that take several cycles.
//  - If nobody has the grant, give it to the next one in the circle that asks, in the same cycle.
//  - The winner keeps the grant until a cycle in which last = 1. Its req may go away in between.
//  - In the cycle after that, somebody else can get it.
module rr_hold #(parameter N = 4) (
  input  logic         clk, rst_n,
  input  logic [N-1:0] req,
  input  logic         last,            // the one who has the grant is finished in this cycle
  output logic [N-1:0] grant
);
  assign grant = 0;   // TODO
endmodule
