// The LED changes every HALF cycles. With 100 MHz and HALF = 50 million, that is once in half a second.
module blink #(
  parameter HALF = 50_000_000
) (
  input  logic clk, rst_n,
  output logic led
);
  logic [$clog2(HALF)-1:0] count;

  always_ff @(posedge clk)
    if (!rst_n) begin
      count <= 0;
      led   <= 0;
    end else if (count == HALF - 1) begin
      count <= 0;
      led   <= ~led;
    end else
      count <= count + 1;
endmodule
