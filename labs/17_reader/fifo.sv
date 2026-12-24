// A queue: what comes in first goes out first. DEPTH must be a power of two.
module fifo #(parameter W = 8, DEPTH = 8) (
  input  logic         clk, rst_n,
  input  logic         in_valid,
  output logic         in_ready,        // 0 when full
  input  logic [W-1:0] in_data,
  output logic         out_valid,       // 0 when empty
  input  logic         out_ready,
  output logic [W-1:0] out_data
);
  localparam A = $clog2(DEPTH);
  logic [W-1:0] mem [0:DEPTH-1];
  logic [A:0]   wr, rd;                 // one bit more than an address needs

  assign out_valid = (wr != rd);
  assign in_ready  = !(wr[A] != rd[A] && wr[A-1:0] == rd[A-1:0]);
  assign out_data  = mem[rd[A-1:0]];

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      wr <= 0;
      rd <= 0;
    end else begin
      if (in_valid && in_ready)   wr <= wr + 1;
      if (out_valid && out_ready) rd <= rd + 1;
    end

  always_ff @(posedge clk)
    if (in_valid && in_ready) mem[wr[A-1:0]] <= in_data;
endmodule
