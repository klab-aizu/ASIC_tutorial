module tb_debounce;
  logic clk = 0, rst_n = 0, button = 0, clean, want = 0;
  int errors = 0, same = 0, changes = 0;
  debounce #(.N(20)) dut (.*);
  always #5 clk = ~clk;

  always @(posedge clk) if (rst_n) begin       // the model: count how long button differs from want
    if (button == want) same = 0; else same++;
    if (same == 20) begin want = button; same = 0; changes++; end
  end
  always @(negedge clk) if (rst_n && clean !== want) begin
    errors++;
    if (errors <= 5) $display("%0.0f ns: button = %b, clean = %b, expected %b", $realtime, button, clean, want);
  end

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int n = 0; n < 60; n++) begin
      repeat ($urandom_range(12)) begin button = $urandom; repeat (1 + $urandom_range(3)) @(negedge clk); end   // bouncing
      button = n % 2;
      repeat (n < 20 ? 19 + n % 4 : 15 + $urandom_range(20)) @(negedge clk);
    end
    $display("%0d changes of the clean signal", changes);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
