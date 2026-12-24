// A delay of N cycles for 8-bit numbers. After a reset, q must be 0 until the first new number arrives.
// It works, but it needs a flip-flop for each bit. Make it much smaller.
module delay_valid #(
  parameter N = 256
) (
  input  logic       clk, rst_n,
  input  logic [7:0] d,
  output logic [7:0] q
);
  logic [7:0] line [N];

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)
      for (int i = 0; i < N; i++) line[i] <= 0;
    else begin
      line[0] <= d;
      for (int i = 1; i < N; i++) line[i] <= line[i-1];
    end

  assign q = line[N-1];
endmodule
