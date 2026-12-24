module tb_gray;
  logic [7:0] r, g, b, y;
  real exact, e, worst = 0;
  int errors = 0, n = 0;
  gray dut (.*);

  task try(int i, int j, int k);
    r = i;  g = j;  b = k;  exact = 0.299 * i + 0.587 * j + 0.114 * k;
    #1 n++;
    e = y - exact;  if (e < 0) e = -e;
    if (e > worst) worst = e;
    if (e > 1.0 || $isunknown(y)) begin
      errors++;
      if (errors <= 5) $display("r=%0d g=%0d b=%0d gives %0d, exact value %.2f", r, g, b, y, exact);
    end
  endtask

  initial begin
    for (int i = 0; i < 256; i = i + 5)
      for (int j = 0; j < 256; j = j + 5)
        for (int k = 0; k < 256; k = k + 5) try(i, j, k);
    $display("%0d pixels, largest error %.2f", n, worst);
    try(255, 255, 255);  if (y !== 255) begin errors++; $display("white gives %0d", y); end
    try(0, 0, 0);        if (y !== 0)   begin errors++; $display("black gives %0d", y); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
