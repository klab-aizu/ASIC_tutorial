// Tries every value of a, b and op: 256 x 256 x 8 = 524288 cases.
module tb_alu;
  logic [7:0] a, b, y, want;
  logic [2:0] op;
  logic zero;
  int errors = 0, tests = 0;
  alu dut (.*);

  initial begin
    for (int i = 0; i < 8; i++)
      for (int j = 0; j < 256; j++)
        for (int k = 0; k < 256; k++) begin
          op = i;  a = j;  b = k;
          case (i)                        // the same thing again, with int numbers
            0: want = (j + k) % 256;
            1: want = (j - k + 256) % 256;
            2: want = j & k;
            3: want = j | k;
            4: want = j ^ k;
            5: want = (j < k) ? 1 : 0;
            6: want = (j * (1 << (k % 8))) % 256;
            7: want = j / (1 << (k % 8));
          endcase
          #1 tests++;
          if (y !== want || zero !== (want == 0)) begin
            errors++;
            if (errors <= 5) $display("op=%0d a=%0d b=%0d: y=%0d zero=%b, expected %0d", op, a, b, y, zero, want);
          end
        end
    $display("%0d tests, %0d errors", tests, errors);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
