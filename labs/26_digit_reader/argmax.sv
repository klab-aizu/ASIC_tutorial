// Which of the ten scores is the largest? (exercise 2 of session 24). B = number of bits of a score
module argmax #(parameter B = 17) (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  input  logic signed [B-1:0] score,
  output logic               out_valid,
  output logic        [3:0]  digit
);
  logic signed [B-1:0] best;
  logic        [3:0]  n;
  logic               better;

  assign better = (n == 0) || (score > best);

  always_ff @(posedge clk)
    if (in_valid && better) begin
      best  <= score;
      digit <= n;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= in_valid && (n == 9);
      if (in_valid) n <= (n == 9) ? 0 : n + 1;
    end
endmodule
