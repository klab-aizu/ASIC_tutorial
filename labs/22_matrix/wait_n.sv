// Gives out its input N clock edges later. With N = 0 it's only a wire.
module wait_n #(parameter N = 1) (
  input  logic              clk, clear,
  input  logic signed [7:0] in,
  output logic signed [7:0] out
);
  logic [8*N+7:0] line;                 // the newest number is on the right
  generate
    if (N == 0) assign out = in;
    else begin : chain
      always_ff @(posedge clk)
        if (clear) line <= 0;
        else       line <= {line, in};
      assign out = line[8*N-1 -: 8];
    end
  endgenerate
endmodule
