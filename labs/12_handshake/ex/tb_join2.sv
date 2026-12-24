module tb_join2;
  logic a_valid, a_ready, b_valid, b_ready, out_valid, out_ready;
  logic [7:0] a_data, b_data;
  logic [8:0] out_data;
  int errors = 0;
  logic all;
  join2 dut (.*);
  initial begin
    for (int i = 0; i < 8; i++) begin
      {a_valid, b_valid, out_ready} = i;  a_data = $urandom;  b_data = $urandom;
      all = &{a_valid, b_valid, out_ready};
      #1;
      if (out_valid !== (a_valid && b_valid)) begin errors++; $display("a_valid %b, b_valid %b, out_ready %b: out_valid = %b, expected %b", a_valid, b_valid, out_ready, out_valid, a_valid && b_valid); end
      if ((a_valid && a_ready) !== all) begin errors++; $display("a_valid %b, b_valid %b, out_ready %b: a_ready = %b, so a %s", a_valid, b_valid, out_ready, a_ready, all ? "doesn't move" : "is lost"); end
      if ((b_valid && b_ready) !== all) begin errors++; $display("a_valid %b, b_valid %b, out_ready %b: b_ready = %b, so b %s", a_valid, b_valid, out_ready, b_ready, all ? "doesn't move" : "is lost"); end
      if (all && out_data !== a_data + b_data) begin errors++; $display("%0d + %0d gives %0d", a_data, b_data, out_data); end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
