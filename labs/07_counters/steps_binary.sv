// N outputs that take turns: a counter and a decoder.
module steps_binary #(parameter N = 16) (
  input  logic         clk, rst_n, en,
  output logic [N-1:0] step
);
  logic [$clog2(N)-1:0] count;
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)  count <= 0;
    else if (en) count <= (count == N - 1) ? 0 : count + 1;
  always_comb begin
    step = 0;
    step[count] = 1;
  end
endmodule
