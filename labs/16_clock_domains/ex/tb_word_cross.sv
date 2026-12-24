module tb_word_cross;
  logic clk_a = 0, clk_b = 0, rst_a_n = 0, rst_b_n = 0, in_valid = 0, in_ready, out_valid;
  logic [15:0] in_data = 0, out_data;
  int errors = 0, n = 0, m = 0;
  real ta = 5.0, tb = 3.3;
  word_cross dut (.*);
  always #(ta) clk_a = ~clk_a;
  always #(tb) clk_b = ~clk_b;
  function logic [15:0] item(input int k);  item = k * 40503 + 7; endfunction
  logic went = 0;
  always @(posedge clk_a) if (rst_a_n) begin went = in_valid && in_ready;  if (went) n = n + 1; end
  always @(negedge clk_a) if (rst_a_n) begin
    if (went || !in_valid) in_valid = $urandom;
    went = 0;  in_data = in_valid ? item(n) : $urandom;
  end
  always @(negedge clk_b) if (rst_b_n && out_valid !== 0) begin
    if (out_valid !== 1 || out_data !== item(m)) begin errors++; if (errors <= 5) $display("%0.1f ns: word %0d is %h, expected %h", $realtime, m, out_data, item(m)); end
    m = m + 1;
  end
  initial begin
    #40 rst_a_n = 1;  rst_b_n = 1;
    #50000 $display("clk_b is faster: %0d words, %0d errors", m, errors);
    if (m < 300) begin errors++; $display("too few words"); end
    tb = 17.9;
    #50000 $display("clk_b is slower: %0d words, %0d errors", m, errors);
    if (n - m > 1 || m < 500) begin errors++; $display("%0d words were sent, %0d came out", n, m); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
