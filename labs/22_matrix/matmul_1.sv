// C = A * B for 4x4 matrices with one multiplier. The matrices are in two memories outside.
// Each memory gives one number per cycle, one clock edge after the address.
module matmul_1 (
  input  logic               clk, rst_n,
  input  logic               start,
  output logic               busy,
  output logic        [3:0]  a_addr, b_addr,      // {row, column}
  input  logic signed [7:0]  a_data, b_data,
  output logic               out_valid,           // C comes row by row
  output logic signed [17:0] c
);
  logic [1:0] i, j, k;                            // the three loops
  logic       first, last, valid;                 // the same facts for the data, one cycle later
  logic signed [15:0] p;

  assign a_addr = {i, k};
  assign b_addr = {k, j};

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      busy      <= 0;
      {i, j, k} <= 0;
      valid     <= 0;
      first     <= 0;
      last      <= 0;
      out_valid <= 0;
    end else begin
      if (start) busy <= 1;
      else if (busy) begin
        {i, j, k} <= {i, j, k} + 1;               // k is the inner loop, i the outer one
        if ({i, j, k} == 63) busy <= 0;
      end
      valid     <= busy;
      first     <= (k == 0);
      last      <= busy && (k == 3);
      out_valid <= last;
    end

  assign p = a_data * b_data;
  always_ff @(posedge clk)
    if (valid) c <= first ? p : c + p;
endmodule
