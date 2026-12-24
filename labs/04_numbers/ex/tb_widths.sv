module tb_widths;
  logic [7:0] a, b, c, d;
  logic signed [7:0] s, t;
  int errors = 0;
  widths dut (.a, .b, .c, .d, .s, .t, .sum4(), .prod(), .mac(), .diff(), .sprod());

  task check(string name, int got, int bits, int want, int ideal);
    if (got !== want) begin
      errors++;
      $display("%s: %0d bits are not enough, the result is %0d and should be %0d", name, bits, got, want);
    end else if (bits > ideal) begin
      errors++;
      $display("%s: %0d bits are more than you need", name, bits);
    end
  endtask

  initial begin
    a = 255; b = 255; c = 255; d = 255; s = -128; t = -128;
    #10;
    check("sum4 ", dut.sum4,  $bits(dut.sum4),  1020, 10);
    check("prod ", dut.prod,  $bits(dut.prod),  65025, 16);
    check("mac  ", dut.mac,   $bits(dut.mac),   130050, 17);
    check("sprod", dut.sprod, $bits(dut.sprod), 16384, 16);
    b = 0;
    #10 check("diff ", dut.diff, $bits(dut.diff), 255, 9);
    a = 0; b = 255;
    #10 check("diff ", dut.diff, $bits(dut.diff), -255, 9);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
