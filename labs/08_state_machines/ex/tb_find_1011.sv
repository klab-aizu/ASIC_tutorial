module tb_find_1011;
  logic clk = 0, rst_n = 0, bit_in = 0, found;
  logic [3:0] last = 0;
  int errors = 0, seen = 0;
  find_1011 dut (.*);
  always #5 clk = ~clk;

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int i = 0; i < 3000; i++) begin
      bit_in = $urandom;
      @(negedge clk);  last = {last[2:0], bit_in};
      seen += (last == 4'b1011);
      if (found !== (last == 4'b1011)) begin
        errors++;
        if (errors <= 5) $display("bit %0d: the last four bits are %b, found = %b", i, last, found);
      end
    end
    $display("the pattern came %0d times", seen);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
