module tb_traffic;
  logic clk = 0, rst_n = 0, car = 0;
  logic [2:0] main_light, side_light, old_main = 0, old_side = 0;
  int errors = 0, since = 0, cycle = 0;
  traffic dut (.*);
  always #5 clk = ~clk;

  function string name(input logic [2:0] light);
    case (light) 3'b100: name = "red   "; 3'b010: name = "yellow"; 3'b001: name = "green "; default: name = "?     "; endcase
  endfunction

  always @(negedge clk) if (rst_n) begin
    if (main_light != old_main || side_light != old_side) begin
      if (cycle < 90) $display("cycle %3d   main %s   side %s   car %b", cycle, name(main_light), name(side_light), car);
      old_main = main_light;  old_side = side_light;
    end
    if (main_light != 3'b100 && side_light != 3'b100) begin errors++; $display("cycle %0d: nobody has red!", cycle); end
    since = (car && side_light != 3'b001) ? since + 1 : 0;
    if (since > 20) begin errors++; $display("cycle %0d: the car waits forever", cycle); since = 0; end
    cycle++;
  end

  initial begin
    @(negedge clk);  #1 rst_n = 1;
    repeat (25) @(negedge clk);  #1 car = 1;        // main has been green for a long time
    repeat (30) @(negedge clk);  #1 car = 0;
    repeat (5000) begin @(negedge clk); #1 if ($urandom_range(9) == 0) car = $urandom; end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
