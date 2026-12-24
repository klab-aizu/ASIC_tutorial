module tb_sum8_space;
  logic [7:0] a, b, c, d, e, f, g, h;
  logic [10:0] sum;
  int want, errors = 0;
  sum8_space dut (.*);

  initial begin
    for (int i = 0; i < 1000; i++) begin
      {a, b, c, d} = $urandom;  {e, f, g, h} = $urandom;
      if (i == 0) {a, b, c, d, e, f, g, h} = '1;          // the largest sum
      want = a;  want += b;  want += c;  want += d;  want += e;  want += f;  want += g;  want += h;
      #10;
      if (sum !== want) begin
        errors++;
        if (errors <= 5) $display("%0d+%0d+%0d+%0d+%0d+%0d+%0d+%0d gives %0d, expected %0d", a, b, c, d, e, f, g, h, sum, want);
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 1000 sums are wrong", errors);
    $finish;
  end
endmodule
