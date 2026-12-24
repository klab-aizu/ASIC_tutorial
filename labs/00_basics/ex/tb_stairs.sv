module tb_stairs;
  logic bottom, top, light, want;
  int errors = 0;

  stairs dut (.bottom(bottom), .top(top), .light(light));

  initial begin
    for (int i = 0; i < 4; i++) begin
      bottom = i[0];  top = i[1];
      want = (bottom != top);
      #10;
      if (light === want) $display("ok     bottom %b  top %b  light %b", bottom, top, light);
      else begin errors++; $display("WRONG  bottom %b  top %b  light %b, expected %b", bottom, top, light, want); end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
