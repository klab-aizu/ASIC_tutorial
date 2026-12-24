// Exercise 2: watch a valid/ready connection and count what happens on it
// budget: 4500 um2, 10 ns, limit 10 ns
module meter (
  input  logic        clk, rst_n,
  input  logic        clear,
  input  logic        valid, ready,
  output logic [15:0] moved, stalled, idle, longest
);
  assign moved   = 0;     // TODO
  assign stalled = 0;
  assign idle    = 0;
  assign longest = 0;
endmodule
