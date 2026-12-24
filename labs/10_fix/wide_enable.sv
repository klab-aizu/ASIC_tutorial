// One enable signal for 4096 flip-flops.
module wide_enable (
  input  logic          clk, start,
  input  logic [4095:0] d,
  output logic [4095:0] q
);
  logic en;

  always_ff @(posedge clk) begin
    en <= start;
    if (en) q <= d;
  end
endmodule
