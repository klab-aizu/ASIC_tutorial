// Counts 0, 1, ... N-1, 0, 1, ... It moves only in cycles with en = 1.
module counter #(parameter N = 10) (
  input  logic                 clk, rst_n,
  input  logic                 en,
  output logic [$clog2(N)-1:0] count,
  output logic                 last      // 1 during the last count, together with en
);
  assign last = en && (count == N - 1);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)    count <= 0;
    else if (last) count <= 0;
    else if (en)   count <= count + 1;
endmodule
