module tb_fifo_count;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, out_ready = 0, almost_full;
  logic [7:0] in_data = 0, out_data;
  logic [2:0] level;
  int errors = 0, first = 0, last = 0, n;
  fifo_count dut (.*);
  always #5 clk = ~clk;
  logic [7:0] list [0:99999];
  task cycle(input logic iv, input logic ordy);
    in_valid = iv;  out_ready = ordy;  in_data = $urandom;  n = last - first;
    #1;
    if (level !== n || in_ready !== (n < 6) || out_valid !== (n > 0) || almost_full !== (n >= 4)) begin
      errors++;
      if (errors <= 5) $display("%0.0f ns: %0d items inside, level = %0d, in_ready = %b, out_valid = %b, almost_full = %b", $realtime, n, level, in_ready, out_valid, almost_full);
    end
    if (n > 0 && out_data !== list[first]) begin errors++; if (errors <= 5) $display("%0.0f ns: out_data = %0d, expected %0d", $realtime, out_data, list[first]); end
    @(posedge clk);
    if (iv && n < 6) begin list[last] = in_data;  last++; end
    if (ordy && n > 0) first++;
    @(negedge clk);
  endtask
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    repeat (8) cycle(1, 0);
    repeat (8) cycle(0, 1);
    repeat (20) cycle(1, 1);
    repeat (5000) cycle($urandom, $urandom);
    repeat (5000) cycle($urandom_range(3) != 0, $urandom);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
