module tb_smooth;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [7:0] x = 0, y;
  int list [0:4999];
  int sent = 0, got = 0, errors = 0;
  smooth dut (.*);
  always #5 clk = ~clk;
  function int s(input int n);  s = (n < 0) ? 0 : list[n]; endfunction
  function int want(input int n);  want = (s(n) + 4*s(n-1) + 6*s(n-2) + 4*s(n-3) + s(n-4) + 8) / 16; endfunction
  always @(posedge clk) if (rst_n) begin
    if (out_valid === 1) begin
      if (got >= sent || y !== want(got)) begin errors++; if (errors <= 5) $display("%0.0f ns: pixel %0d is %0d, expected %0d", $realtime, got, y, want(got)); end
      got = got + 1;
    end
    if (in_valid) begin list[sent] = x;  sent = sent + 1; end
  end
  initial begin
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    for (int i = 0; i < 3000; i++) begin
      @(negedge clk);  in_valid = (i < 1000) ? 1 : $urandom;  x = (i < 20) ? 255 : $urandom;
    end
    @(negedge clk) in_valid = 0;
    repeat (20) @(negedge clk);
    if (got != sent) begin errors++; $display("%0d pixels went in, %0d came out", sent, got); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
