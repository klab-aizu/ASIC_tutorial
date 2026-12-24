module tb_conv_layer;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, out_ready = 1, went = 0;
  logic [7:0] pixel = 0, out;
  int pix [0:587], want [0:1727], sent = 0, got = 0, errors = 0, cyc = 0, t [0:3], file, r, v;
  conv_layer dut (.*);
  always #5 clk = ~clk;
  function int number();  r = $fscanf(file, "%d", v);  number = v; endfunction
  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    if (out_valid === 1 && out_ready) begin
      if (out !== want[got]) begin errors++; if (errors <= 5) $display("picture %0d, window %0d, kernel %0d: %0d, expected %0d", got / 576, (got % 576) / 4, got % 4, out, want[got]); end
      got = got + 1;
      if (got % 576 == 0) t[got / 576] = cyc;
    end
    went = in_valid && in_ready;  if (went) sent = sent + 1;
  end
  always @(negedge clk) if (rst_n) begin
    if (went) in_valid = 0;                                      // the third picture comes with pauses, and its results have to wait
    if (!in_valid) in_valid = (sent < 588) && (sent < 392 || $urandom_range(3) == 0);
    pixel = in_valid ? pix[sent] : 0;
    out_ready = (got < 1152) || $urandom_range(1);
  end
  initial begin
    file = $fopen("vectors.txt", "r");
    for (int p = 0; p < 3; p++) begin
      for (int i = 0; i < 196; i++) pix[196*p+i] = number();
      for (int i = 0; i < 576; i++) want[576*p+i] = number();
    end
    t[0] = 0;
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while (got < 1728 && cyc < 20000) @(negedge clk);
    repeat (20) @(negedge clk);
    if (got != 1728) begin errors++; $display("%0d values came, there should be 1728", got); end
    else $display("first picture finished after %0d cycles, the second one %0d cycles later", t[1], t[2] - t[1]);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
