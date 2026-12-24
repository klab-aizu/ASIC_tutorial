// A filter with 16 taps, written as for an ASIC: one line of registers, and everything else in one cycle.
module fir_asic (
  input  logic               clk, rst_n,
  input  logic signed [15:0] x,
  output logic signed [35:0] y
);
  // a low-pass filter; the numbers are the same from both ends
  localparam logic signed [15:0] C [16] = '{-65, -189, -372, -229, 844, 3055, 5739, 7601, 7601, 5739, 3055, 844, -229, -372, -189, -65};

  logic signed [15:0] line [16];
  logic signed [35:0] sum;

  always_comb begin
    sum = 0;
    for (int i = 0; i < 16; i++) sum += line[i] * C[i];
  end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      for (int i = 0; i < 16; i++) line[i] <= 0;
      y <= 0;
    end else begin
      line[0] <= x;
      for (int i = 1; i < 16; i++) line[i] <= line[i-1];
      y <= sum;
    end
endmodule
