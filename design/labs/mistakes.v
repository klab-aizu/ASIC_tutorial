// Practice file for docs/02_synthesis/06_mistakes.md. It contains three mistakes on purpose.
module mistakes (
  input  wire       clk, en, a, b, c, d,
  input  wire [1:0] sel,
  output reg        y, q,
  output wire       z, w
);
  always @*
    case (sel)
      2'd0: y = a;
      2'd1: y = b;
      2'd2: y = c;
    endcase

  always @(posedge clk) if (en) q <= d;

  assign z = a;
  assign z = b;

  wire unused;
  assign w = unused & a;
endmodule
