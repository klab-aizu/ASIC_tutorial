// How far is the result from the exact one? Compares several values of F.
module tb_scale;
  logic signed [15:0] x;
  logic signed [15:0] y [4:15];
  real worst [4:15];
  real e;

  for (genvar f = 4; f <= 15; f++) begin : g
    scale #(.F(f)) dut (.x(x), .y(y[f]));
  end

  initial begin
    for (int f = 4; f <= 15; f++) worst[f] = 0;
    for (int i = -32768; i < 32768; i = i + 7) begin
      x = i;
      #1;
      for (int f = 4; f <= 15; f++) begin
        e = y[f] - 0.70710678 * i;
        if (e < 0) e = -e;
        if (e > worst[f]) worst[f] = e;
      end
    end
    for (int f = 4; f <= 15; f++) $display("F = %2d   K = %5d   largest error %8.2f", f, $rtoi(0.70710678 * (1 << f) + 0.5), worst[f]);
    $finish;
  end
endmodule
