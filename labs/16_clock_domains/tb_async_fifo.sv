module tb_async_fifo;
  logic wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0;
  logic in_valid = 0, in_ready, out_valid, out_ready = 0;
  logic [7:0] in_data = 0, out_data;
  int errors = 0, n = 0, m = 0;
  real tw = 5.0, tr = 3.3;                     // half a period of each clock, in ns
  async_fifo dut (.*);
  always #(tw) wclk = ~wclk;
  always #(tr) rclk = ~rclk;
  function logic [7:0] item(input int k);  item = k * 37 + (k >> 8); endfunction

  logic went = 0;
  always @(posedge wclk) if (wrst_n) begin went = in_valid && in_ready;  if (went) n = n + 1; end
  always @(negedge wclk) if (wrst_n) begin
    if (went || !in_valid) in_valid = $urandom_range(3) != 0;
    went = 0;  in_data = item(n);
  end
  always @(posedge rclk) if (rrst_n && out_valid && out_ready) begin
    if (out_data !== item(m)) begin errors++; if (errors <= 5) $display("%0.1f ns: item %0d is %0d, expected %0d", $realtime, m, out_data, item(m)); end
    m = m + 1;
  end
  always @(negedge rclk) out_ready = $urandom_range(3) != 0;

  initial begin
    #40 wrst_n = 1;  rrst_n = 1;
    #100000 $display("write clock 100 MHz, read clock 152 MHz: %0d items, %0d errors", m, errors);
    tr = 11.7;
    #100000 $display("write clock 100 MHz, read clock  43 MHz: %0d items, %0d errors", m, errors);
    if (errors == 0 && m > 5000 && n - m <= 8) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
