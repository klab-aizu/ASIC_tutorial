// A wrong register: it doesn't care whether the receiver is ready.
module deaf #(parameter W = 8) (
  input  logic         clk, rst_n,
  input  logic         in_valid,
  output logic         in_ready,
  input  logic [W-1:0] in_data,
  output logic         out_valid,
  input  logic         out_ready,
  output logic [W-1:0] out_data
);
  assign in_ready = 1;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) out_valid <= 0;
    else        out_valid <= in_valid;

  always_ff @(posedge clk)
    if (in_valid) out_data <= in_data;
endmodule
