// The number of cycles is free. Each result must come with out_valid, in the right order.
module tb_sad;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [7:0]  a [16], b [16];
  logic [11:0] sum;
  int want [$], w, sent = 0, got = 0, errors = 0;

  sad dut (.*);
  always #5ns clk = ~clk;

  always @(negedge clk) if (rst_n && out_valid !== 0) begin
    if (want.size() == 0 || out_valid === 1'bx) errors++;
    else begin
      w = want.pop_front(); got++;
      if (sum !== w) errors++;
    end
  end

  initial begin
    foreach (a[i]) begin a[i] = 0; b[i] = 0; end
    repeat (20) @(negedge clk);
    rst_n = 1;
    repeat (3000) begin
      @(posedge clk) #1ns;
      in_valid = ($urandom_range(3) != 0);
      w = 0;
      foreach (a[i]) begin
        a[i] = (sent == 5) ? 255 : $urandom; b[i] = (sent == 5) ? 0 : $urandom;
      end
      if (in_valid) begin
        int t; t = 0;
        foreach (a[i]) t += (a[i] > b[i]) ? a[i] - b[i] : b[i] - a[i];
        want.push_back(t); sent++;
      end
    end
    @(posedge clk) #1ns in_valid = 0;
    repeat (40) @(posedge clk);
    if (got != sent) errors++;
    if (errors == 0) $display("RESULT: PASS, %0d results", got); else $display("RESULT: FAIL, %0d errors, %0d of %0d results", errors, got, sent);
    $finish;
  end
endmodule
