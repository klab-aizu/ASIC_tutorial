// The register you will use everywhere: with a reset and an enable.
module register #(parameter W = 8) (
  input  logic         clk,
  input  logic         rst_n,   // 0 clears the register at once
  input  logic         en,      // 1: take d at the next edge, 0: keep the old value
  input  logic [W-1:0] d,
  output logic [W-1:0] q
);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)  q <= 0;
    else if (en) q <= d;
endmodule
