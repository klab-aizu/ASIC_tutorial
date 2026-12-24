// C = A * B for 4x4 matrices with four multipliers: one number of C in each cycle.
// The memories are wider: one row of A and one column of B per cycle.
module matmul_4 (
  input  logic               clk, rst_n,
  input  logic               start,
  output logic               busy,
  output logic        [1:0]  a_row, b_col,
  input  logic        [31:0] a_data, b_data,      // four numbers, the first one in [7:0]
  output logic               out_valid,           // C comes row by row
  output logic signed [17:0] c
);
  logic [1:0] i, j;                               // the loop over k is gone
  logic       valid;
  logic signed [17:0] sum;

  assign a_row = i;
  assign b_col = j;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      busy      <= 0;
      {i, j}    <= 0;
      valid     <= 0;
      out_valid <= 0;
    end else begin
      if (start) busy <= 1;
      else if (busy) begin
        {i, j} <= {i, j} + 1;
        if ({i, j} == 15) busy <= 0;
      end
      valid     <= busy;
      out_valid <= valid;
    end

  always_comb begin
    sum = 0;
    for (int k = 0; k < 4; k++) sum = sum + $signed(a_data[8*k +: 8]) * $signed(b_data[8*k +: 8]);
  end
  always_ff @(posedge clk)
    if (valid) c <= sum;
endmodule
