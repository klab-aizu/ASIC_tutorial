// Registers, an adder, registers. How fast can the clock be?
module add_path #(parameter W = 16) (
  input  logic         clk,
  input  logic [W-1:0] a, b,
  output logic [W-1:0] sum
);
  logic [W-1:0] a_reg, b_reg;

  always_ff @(posedge clk) begin
    a_reg <= a;
    b_reg <= b;
    sum   <= a_reg + b_reg;
  end
endmodule
