// Exercise 2: found is 1 for one cycle after the bits 1, 0, 1, 1 have arrived, in this order.
// The patterns may overlap: 1011011 contains two. The machine has at most five states.
// found depends only on the state.
module find_1011 (
  input  logic clk, rst_n,
  input  logic bit_in,
  output logic found
);
  assign found = 0;   // TODO
endmodule
