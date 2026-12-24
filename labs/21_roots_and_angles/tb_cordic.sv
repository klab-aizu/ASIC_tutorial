module tb_cordic;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid;
  logic signed [15:0] angle = 0, cosine, sine;
  int errors = 0, cyc;
  real rad, ec, es, worst = 0;
  cordic dut (.*);
  always #5 clk = ~clk;
  task go(input int a);
    angle = a;  in_valid = 1;  cyc = 0;
    do begin @(negedge clk);  in_valid = 0;  cyc++; end while (out_valid !== 1 && cyc < 40);
    rad = 3.14159265358979 * a / 32768.0;
    ec = cosine - 16384.0 * $cos(rad);  if (ec < 0) ec = -ec;
    es = sine   - 16384.0 * $sin(rad);  if (es < 0) es = -es;
    if (ec > worst) worst = ec;
    if (es > worst) worst = es;
    if (out_valid !== 1 || !(ec < 3.0) || !(es < 3.0)) begin errors++; if (errors <= 5) $display("angle %0d: cosine %0d, sine %0d", a, cosine, sine); end
  endtask
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    go(0);      $display("  0 degrees: cosine %6d, sine %6d, after %0d cycles", cosine, sine, cyc);
    go(5461);   $display(" 30 degrees: cosine %6d, sine %6d", cosine, sine);
    go(-8192);  $display("-45 degrees: cosine %6d, sine %6d", cosine, sine);
    go(16384);  $display(" 90 degrees: cosine %6d, sine %6d", cosine, sine);
    for (int a = -16384; a <= 16384; a += 7) go(a);
    $display("largest error: %0.2f of 16384", worst);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
