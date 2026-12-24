// N outputs that take turns: a ring of flip-flops with a single 1 in it.
module steps_ring #(parameter N = 16) (
  input  logic         clk, rst_n, en,
  output logic [N-1:0] step
);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)  step <= 1;
    else if (en) step <= {step[N-2:0], step[N-1]};
endmodule
