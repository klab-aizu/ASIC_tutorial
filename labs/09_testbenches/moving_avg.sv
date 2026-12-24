// The average of the last four samples, rounded down. A sample counts when in_valid is 1.
// The result comes one clock cycle after the sample. Samples before the first one count as 0.
module moving_avg (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] in,
  output logic       out_valid,
  output logic [7:0] out
);
  logic [7:0] s1, s2, s3;        // the three samples before
  logic [9:0] sum;
  assign sum = in + s1 + s2 + s3;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {s1, s2, s3} <= 0;
      out          <= 0;
      out_valid    <= 0;
    end else begin
      out_valid <= in_valid;
      if (in_valid) begin
        s1  <= in;
        s2  <= s1;
        s3  <= s2;
        out <= sum[9:2];
      end
    end
endmodule
