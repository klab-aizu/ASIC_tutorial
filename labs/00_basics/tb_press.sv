module tb_press;
  logic left, right, run;

  press dut (.left(left), .right(right), .run(run));

  initial begin
    left = 0;  right = 0;
    #10 $display("left %b  right %b  run %b", left, right, run);
    left = 1;  right = 0;
    #10 $display("left %b  right %b  run %b", left, right, run);
    left = 0;  right = 1;
    #10 $display("left %b  right %b  run %b", left, right, run);
    left = 1;  right = 1;
    #10 $display("left %b  right %b  run %b", left, right, run);
    $finish;
  end
endmodule
