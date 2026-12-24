module tb_largest3;
  logic [7:0] a, b, c, y;

  largest3 dut (.a(a), .b(b), .c(c), .y(y));

  initial begin
    a = 5;  b = 9;  c = 3;    #10 $display("a = %0d, b = %0d, c = %0d, y = %0d", a, b, c, y);
    a = 5;  b = 9;  c = 40;   #10 $display("a = %0d, b = %0d, c = %0d, y = %0d", a, b, c, y);
    a = 80; b = 9;  c = 40;   #10 $display("a = %0d, b = %0d, c = %0d, y = %0d", a, b, c, y);
    $finish;
  end
endmodule
