module tb_fifo;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, out_ready = 0;
  logic [7:0] in_data = 0, out_data;
  int errors = 0;
  fifo dut (.*);
  always #5 clk = ~clk;

  // The model: a long list and two numbers
  logic [7:0] list [0:99999];
  int first = 0, last = 0, most = 0;

  task cycle(input logic iv, input logic ordy);
    in_valid = iv;  out_ready = ordy;  in_data = $urandom;
    #1;
    if (in_ready !== (last - first < 8))  begin errors++; if (errors <= 5) $display("%0.0f ns: %0d items inside, in_ready = %b", $realtime, last - first, in_ready); end
    if (out_valid !== (last != first))    begin errors++; if (errors <= 5) $display("%0.0f ns: %0d items inside, out_valid = %b", $realtime, last - first, out_valid); end
    if (last != first && out_data !== list[first]) begin errors++; if (errors <= 5) $display("%0.0f ns: out_data = %0d, expected %0d", $realtime, out_data, list[first]); end
    @(posedge clk);
    if (iv && last - first < 8) begin
      if (ordy && last != first) first++;
      list[last] = in_data;  last++;
    end else if (ordy && last != first) first++;
    if (last - first > most) most = last - first;
    @(negedge clk);
  endtask

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    repeat (10) cycle(1, 0);                  // fill it, and try to go on
    repeat (10) cycle(0, 1);                  // empty it, and try to go on
    repeat (20) cycle(1, 1);                  // both at the same time
    repeat (5000) cycle($urandom, $urandom);
    repeat (5000) cycle($urandom_range(3) != 0, $urandom);         // mostly full
    repeat (5000) cycle($urandom, $urandom_range(3) != 0);         // mostly empty
    $display("%0d items went through, at most %0d inside", first, most);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
