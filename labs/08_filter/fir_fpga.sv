// The same filter for an FPGA: one DSP for each tap, and each of them adds its part to a running sum.
module fir_fpga (
  input  logic               clk,
  input  logic signed [15:0] x,
  output logic signed [35:0] y
);
  // a low-pass filter; the numbers are the same from both ends
  localparam logic signed [15:0] C [16] = '{-65, -189, -372, -229, 844, 3055, 5739, 7601, 7601, 5739, 3055, 844, -229, -372, -189, -65};

  logic signed [15:0] a [16], b [16];    // x moves on by two registers in each tap
  logic signed [31:0] m [16];            // the products
  logic signed [35:0] p [16];            // the sum moves on by one register in each tap

  always_ff @(posedge clk)
    for (int i = 0; i < 16; i++) begin
      a[i] <= (i == 0) ? x : b[i-1];
      b[i] <= a[i];
      m[i] <= a[i] * C[i];
      p[i] <= (i == 0) ? m[i] : p[i-1] + m[i];
    end

  assign y = p[15];
endmodule
