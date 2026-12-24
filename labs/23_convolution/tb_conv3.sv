module tb_conv3;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [7:0] pixel = 0, out;
  logic [71:0] kernel = 0;
  logic [2:0] shift = 0;
  int data [0:3071], want [0:2851], errors = 0, got, cyc, first, file, pic, r;
  conv3 dut (.*);
  always #5 clk = ~clk;
  function logic [71:0] same(input int corner, input int side, input int middle);   // a symmetric kernel
    logic [7:0] c, s, m;
    c = corner;  s = side;  m = middle;
    same = {c, s, c, s, m, s, c, s, c};
  endfunction
  task run(input string name, input logic pauses);
    for (int i = 0; i < 2852; i++) r = $fscanf(file, "%d", want[i]);
    pic = $fopen({name, ".pgm"}, "w");  $fwrite(pic, "P2\n62 46\n255\n");
    rst_n = 0;  repeat (2) @(negedge clk);  rst_n = 1;
    got = 0;  cyc = 0;  first = 0;
    for (int n = 0; n < 3080; n += in_valid) begin
      in_valid = (n < 3072) && !(pauses && $urandom_range(3) == 0);  pixel = in_valid ? data[n] : $urandom;
      if (n >= 3072) n++;
      @(negedge clk);  cyc++;
      if (out_valid === 1) begin
        if (got == 0) first = cyc;
        if (got < 2852 && out !== want[got]) begin errors++; if (errors <= 5) $display("%s, line %0d, column %0d: %0d, expected %0d", name, got / 62, got % 62, out, want[got]); end
        $fwrite(pic, "%0d\n", out);  got++;
      end
    end
    in_valid = 0;  $fclose(pic);
    $display("%-5s %0d pixels came, the first one after %0d cycles, the last one before cycle %0d", name, got, first, cyc);
    if (got != 2852) begin errors++; $display("there should be 62 * 46 = 2852"); end
  endtask
  initial begin
    file = $fopen("vectors.txt", "r");
    pic = $fopen("input.pgm", "w");  $fwrite(pic, "P2\n64 48\n255\n");
    for (int i = 0; i < 3072; i++) begin r = $fscanf(file, "%d", data[i]);  $fwrite(pic, "%0d\n", data[i]); end
    $fclose(pic);
    kernel = same(1, 2, 4);    shift = 4;  run("blur", 0);
    kernel = same(-1, -1, 8);  shift = 0;  run("edges", 1);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
