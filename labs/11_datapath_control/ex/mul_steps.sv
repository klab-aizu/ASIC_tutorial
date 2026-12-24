// Exercise 2: multiply two 16-bit numbers in 16 steps, with one adder and without *.
// start = 1 while busy = 0 takes a and b. done is 1 for one cycle when p = a * b is ready.
// At most 20 cycles from start to done.
module mul_steps (
  input  logic        clk, rst_n,
  input  logic        start,
  input  logic [15:0] a, b,
  output logic        busy,
  output logic        done,
  output logic [31:0] p
);
  assign busy = 0;   // TODO
  assign done = 0;
  assign p    = 0;
endmodule
