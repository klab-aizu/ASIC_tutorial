// The same filter with 8 DSPs.
module fir_half (
  input  logic               clk,
  input  logic signed [15:0] x,
  output logic signed [35:0] y
);
  // the first half of the numbers; the second half is the same, from the other end
  localparam logic signed [15:0] C [8] = '{-65, -189, -372, -229, 844, 3055, 5739, 7601};

  // your code
endmodule
