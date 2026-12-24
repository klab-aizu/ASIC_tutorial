module tb_edge_detect;
  logic clk = 0, rst_n = 0, button = 0, rise, old = 0;
  int errors = 0;
  edge_detect dut (.*);
  always #5 clk = ~clk;

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int i = 0; i < 500; i++) begin
      @(negedge clk);
      old = button;                       // the value the last clock edge has seen
      button = ($urandom_range(3) == 0) ? ~button : button;
      #2 if (rise !== (button & ~old)) begin
        errors++;
        if (errors <= 5) $display("cycle %0d: button was %b, is %b, rise = %b", i, old, button, rise);
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
