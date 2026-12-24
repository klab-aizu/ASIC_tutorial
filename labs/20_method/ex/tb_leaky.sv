module tb_leaky;
  logic clk = 0, rst_n = 0, in_valid = 0;
  logic [7:0] x = 0, y;
  int s = 0, errors = 0;
  leaky dut (.*);
  always #5 clk = ~clk;
  task send(input logic v, input int value);
    in_valid = v;  x = value;  @(negedge clk);
    if (v) s = s + value - s / 8;
    if (y !== s / 8) begin errors++; if (errors <= 5) $display("x = %0d: y = %0d, expected %0d", x, y, s / 8); end
  endtask
  initial begin
    @(negedge clk);  rst_n = 1;
    for (int i = 0; i < 5; i++) begin send(1, 100);  if (i < 5) $display("sample %0d, x = 100: y = %0d", i + 1, y); end
    repeat (100) send(1, 100);
    $display("after 100 more:      y = %0d", y);
    repeat (100) send(1, 0);
    $display("then 100 times x = 0: y = %0d", y);
    repeat (100) send(1, 255);
    for (int i = 0; i < 3000; i++) send($urandom_range(3) != 0, $urandom_range(255));
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
