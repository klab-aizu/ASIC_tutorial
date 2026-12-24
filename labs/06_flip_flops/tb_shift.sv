// needs: shift_good.sv shift_bad.sv
module tb_shift;
  logic clk = 0;
  logic [7:0] in = 0, a1, b1, c1, a2, b2, c2;
  shift_good good (.clk, .in, .a(a1), .b(b1), .c(c1));
  shift_bad  bad  (.clk, .in, .a(a2), .b(b2), .c(c2));
  always #5 clk = ~clk;

  initial begin
    $display("         with <=        with =");
    $display("in |   a   b   c  |   a   b   c");
    for (int i = 1; i <= 5; i++) begin
      @(negedge clk);  in = i;
      @(posedge clk);  #1 $display("%2d | %3d %3d %3d  | %3d %3d %3d", in, a1, b1, c1, a2, b2, c2);
    end
    $finish;
  end
endmodule
