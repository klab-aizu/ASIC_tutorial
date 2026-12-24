// needs: counter.sv
module tb_ser2par;
  logic clk = 0, rst_n = 0, en = 0, bit_in = 0, valid;
  logic [7:0] data, sent;
  int errors = 0, seen = 0;
  ser2par dut (.*);
  always #5 clk = ~clk;

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int n = 0; n < 20; n++) begin
      sent = $urandom;
      for (int i = 7; i >= 0; i--) begin
        while ($urandom_range(2) == 0) begin en = 0; @(negedge clk); if (valid) errors++; end    // a pause
        en = 1;  bit_in = sent[i];
        @(negedge clk);  if (valid !== (i == 0)) errors++;
      end
      en = 0;
      if (valid) seen++;
      if (data !== sent) errors++;
      if (n < 3) $display("sent %b, got %b, valid %b", sent, data, valid);
      @(negedge clk);
      if (valid) errors++;
    end
    if (errors == 0 && seen == 20) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors, %0d bytes", errors, seen);
    $finish;
  end
endmodule
