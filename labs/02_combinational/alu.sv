// A small arithmetic and logic unit. Every result is computed all the time, op chooses one.
module alu (
  input  logic [7:0] a, b,
  input  logic [2:0] op,
  output logic [7:0] y,
  output logic       zero
);
  always_comb
    case (op)
      3'd0:    y = a + b;
      3'd1:    y = a - b;
      3'd2:    y = a & b;
      3'd3:    y = a | b;
      3'd4:    y = a ^ b;
      3'd5:    y = {7'b0, a < b};
      3'd6:    y = a << b[2:0];
      default: y = a >> b[2:0];
    endcase

  assign zero = (y == 0);
endmodule
