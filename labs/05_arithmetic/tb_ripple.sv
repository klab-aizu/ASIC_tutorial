// needs: add.sv
module tb_ripple;
  logic [15:0] a, b;
  logic [16:0] s, y;
  int errors = 0;
  ripple #(16) dut (.a, .b, .s);
  add    #(16) ref_add (.a, .b, .y);
  initial begin
    for (int i = 0; i < 10000; i++) begin
      a = $urandom;  b = $urandom;
      if (i == 0) begin a = 16'hFFFF; b = 1; end      // the carry goes through all bits
      #10 if (s !== y) errors++;
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
