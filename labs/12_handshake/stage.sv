// A register between two blocks that talk with valid and ready.
module stage #(parameter W = 8) (
  input  logic         clk, rst_n,
  input  logic         in_valid,
  output logic         in_ready,
  input  logic [W-1:0] in_data,
  output logic         out_valid,
  input  logic         out_ready,
  output logic [W-1:0] out_data
);
  assign in_ready = !out_valid || out_ready;   // empty, or getting empty at this edge

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)        out_valid <= 0;
    else if (in_ready) out_valid <= in_valid;

  always_ff @(posedge clk)
    if (in_ready && in_valid) out_data <= in_data;
endmodule
