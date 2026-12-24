// Exercise 2: mix two colours. y = (a * alpha + b * (255 - alpha) + 128) / 256, everything unsigned.
// A new pixel can come in every cycle. The latency is free, but out_valid must come together with y.
// budget: 7500 um2, 4 ns, limit 4 ns
module blend (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] a, b, alpha,
  output logic       out_valid,
  output logic [7:0] y
);
  // This works, but it's too slow. TODO: cut it into stages
  logic [16:0] sum;
  assign sum = a * alpha + b * (8'd255 - alpha) + 17'd128;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) out_valid <= 0;
    else        out_valid <= in_valid;

  always_ff @(posedge clk) y <= sum[15:8];
endmodule
