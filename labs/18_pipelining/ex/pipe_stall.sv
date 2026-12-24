// Exercise 3: a pipeline that can stop. y = (a + b) * c in three stages.
// The function and the stages are right. But the receiver may not be ready, and then nothing may get lost.
// Both sides use valid and ready as in session 12. No FIFO is needed.
module pipe_stall (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  a, b, c,
  output logic        out_valid,
  input  logic        out_ready,
  output logic [16:0] y
);
  logic        v0, v1;
  logic [7:0]  a0, b0, c0, c1;
  logic [8:0]  s1;

  assign in_ready = 1;   // TODO: this pipeline never stops

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, v1, v0} <= 0;
    else        {out_valid, v1, v0} <= {v1, v0, in_valid};

  always_ff @(posedge clk) begin
    {a0, b0, c0} <= {a, b, c};
    s1 <= a0 + b0;   c1 <= c0;
    y  <= s1 * c1;
  end
endmodule
