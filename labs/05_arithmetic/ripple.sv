// needs: full_adder.sv
// A ripple-carry adder: W full adders, each one waits for the carry of the one before.
module ripple #(parameter W = 16) (
  input  logic [W-1:0] a, b,
  output logic [W:0]   s
);
  logic [W:0] c;
  assign c[0] = 0;
  for (genvar i = 0; i < W; i++) begin : bits
    full_adder fa (.a(a[i]), .b(b[i]), .cin(c[i]), .s(s[i]), .cout(c[i+1]));
  end
  assign s[W] = c[W];
endmodule
