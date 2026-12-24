// 1 if the number of ones in x is odd. The loop makes a chain: every XOR waits for the one before.
module xor_chain #(parameter W = 16) (
  input  logic [W-1:0] x,
  output logic         odd
);
  always_comb begin
    odd = 0;
    for (int i = 0; i < W; i++) odd = odd ^ x[i];
  end
endmodule
