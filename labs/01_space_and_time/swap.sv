// Two registers that exchange their values at every clock edge.
module swap (
  input  logic       clk,
  input  logic       load,
  input  logic [7:0] a_in, b_in,
  output logic [7:0] a, b
);
  always_ff @(posedge clk)
    if (load) begin
      a <= a_in;
      b <= b_in;
    end else begin
      a <= b;
      b <= a;
    end
endmodule
