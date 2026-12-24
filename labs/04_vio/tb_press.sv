module tb_press;
  logic clk = 0, rst_n = 0, btn = 0;
  logic [3:0] step = 1;
  logic [7:0] total, want = 0;
  int errors = 0;

  press dut (.*);
  always #5ns clk = ~clk;

  // hold the button for n cycles, then let it go
  task push(input int n, input logic [3:0] s);
    @(negedge clk) step = s; btn = 1;
    repeat (n) @(negedge clk);
    btn = 0; want += s;
    repeat (3) @(negedge clk);
    if (total !== want) begin
      errors++;
      $display("held for %0d cycles with step %0d: total = %0d, but it should be %0d", n, s, total, want);
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    if (total !== 0) errors++;
    rst_n = 1;
    push(1, 1); push(5, 1); push(20, 3); push(2, 15);
    repeat (20) push(4, 15);             // over 255, back to the start
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
