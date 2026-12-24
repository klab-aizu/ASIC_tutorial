// A stage with two places. in_ready comes from a flip-flop, so the path from out_ready
// back to the sender is cut.
module skid #(parameter W = 8) (
  input  logic         clk, rst_n,
  input  logic         in_valid,
  output logic         in_ready,
  input  logic [W-1:0] in_data,
  output logic         out_valid,
  input  logic         out_ready,
  output logic [W-1:0] out_data
);
  logic         extra_valid;                   // the second place, used only when the receiver stops
  logic [W-1:0] extra;
  assign in_ready = !extra_valid;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      out_valid   <= 0;
      extra_valid <= 0;
    end else if (!out_valid || out_ready) begin   // the output is free
      out_valid   <= extra_valid || in_valid;
      extra_valid <= 0;
    end else if (in_valid && in_ready)            // the output is stuck, and something comes in
      extra_valid <= 1;

  always_ff @(posedge clk) begin
    if (!out_valid || out_ready) out_data <= extra_valid ? extra : in_data;
    if (in_valid && in_ready)    extra    <= in_data;
  end
endmodule
