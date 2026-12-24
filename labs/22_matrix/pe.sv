// One cell of the systolic array. It multiplies the two numbers that come by,
// adds the product to its own sum, and hands both numbers to its neighbours.
module pe (
  input  logic               clk, clear,
  input  logic signed [7:0]  a_in,  b_in,         // from the left, from above
  output logic signed [7:0]  a_out, b_out,        // to the right, down
  output logic signed [17:0] sum
);
  always_ff @(posedge clk)
    if (clear) begin
      a_out <= 0;
      b_out <= 0;
      sum   <= 0;
    end else begin
      a_out <= a_in;
      b_out <= b_in;
      sum   <= sum + a_in * b_in;
    end
endmodule
