module tb_select_adder;
  logic [31:0] a, b;
  logic [32:0] s, want;
  int errors = 0;
  select_adder dut (.*);
  initial begin
    for (int i = 0; i < 20000; i++) begin
      a = $urandom;  b = $urandom;
      if (i < 32) begin a = 32'hFFFF_FFFF >> i; b = 1; end       // long carries
      want = {1'b0, a} + {1'b0, b};
      #1 if (s !== want) begin
        errors++;
        if (errors <= 5) $display("%h + %h gives %h, expected %h", a, b, s, want);
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 20000 sums are wrong", errors);
    $finish;
  end
endmodule
