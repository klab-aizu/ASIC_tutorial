module tb_larger;
  logic [7:0] a, b, y;

  larger dut (.a(a), .b(b), .y(y));

  initial begin
    a = 5;    b = 9;    #10 $display("a = %0d, b = %0d, y = %0d", a, b, y);
    a = 200;  b = 9;    #10 $display("a = %0d, b = %0d, y = %0d", a, b, y);
    a = 7;    b = 7;    #10 $display("a = %0d, b = %0d, y = %0d", a, b, y);
    $finish;
  end
endmodule
