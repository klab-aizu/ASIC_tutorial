// Brings one slow bit into the clock domain of clk.
module sync2 (
  input  logic clk, rst_n,
  input  logic in,             // from another clock
  output logic out
);
  logic first;                 // this one may need a while to decide

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out, first} <= 0;
    else        {out, first} <= {first, in};
endmodule
