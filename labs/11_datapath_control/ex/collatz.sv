// Exercise 3: how many steps does a number need to reach 1?
// If n is even, the next one is n / 2, otherwise 3 * n + 1.
// start = 1 while busy = 0 takes n. done is 1 for one cycle, and steps is the answer.
// One step takes one clock cycle.
module collatz (
  input  logic        clk, rst_n,
  input  logic        start,
  input  logic [7:0]  n,          // 1 to 255
  output logic        busy,
  output logic        done,
  output logic [7:0]  steps
);
  assign busy  = 0;   // TODO
  assign done  = 0;
  assign steps = 0;
endmodule
