// Exercise 3: two clients share one multiplier. A client gives a and b with valid and waits for ready.
// One clock edge after a client was accepted, its product is in p, and its bit in p_valid is 1 for one cycle.
// If both ask all the time, they take turns. If only one asks, it is served in every cycle.
// budget: 2700 um2, 10 ns, limit 10 ns
module share_mul (
  input  logic        clk, rst_n,
  input  logic [1:0]  valid,
  output logic [1:0]  ready,
  input  logic [7:0]  a0, b0, a1, b1,
  output logic [1:0]  p_valid,
  output logic [15:0] p
);
  assign ready   = 0;   // TODO
  assign p_valid = 0;
  assign p       = 0;
endmodule
