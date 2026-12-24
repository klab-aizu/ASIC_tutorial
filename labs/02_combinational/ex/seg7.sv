// Exercise 2: show a hexadecimal digit on a 7-segment display. A 1 switches a segment on.
//      a
//    f   b        seg[0] is a, seg[1] is b, ... seg[6] is g
//      g
//    e   c        blank = 1 switches everything off
//      d
module seg7 (
  input  logic [3:0] digit,
  input  logic       blank,
  output logic [6:0] seg      // written as g f e d c b a
);
  always_comb
    case (digit)
      4'h0:    seg = 7'b0111111;
      4'h1:    seg = 7'b0000110;
      // TODO: 2 to 9, A, b, C, d, E, F, and the input blank
      default: seg = 7'b0000000;
    endcase
endmodule
