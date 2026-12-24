// Counts in Gray code: from one number to the next, only one bit changes.
module gray_count #(parameter A = 4) (
  input  logic         clk, rst_n,
  input  logic         en,
  output logic [A-1:0] bin,
  output logic [A-1:0] gray
);
  logic [A-1:0] next;
  assign next = bin + en;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      bin  <= 0;
      gray <= 0;
    end else begin
      bin  <= next;
      gray <= next ^ (next >> 1);
    end
endmodule
