module tb_moving_avg;
  // 1. The design and its wires
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [7:0] in = 0, out;
  moving_avg dut (.*);

  // 2. The clock, and a limit in case something hangs
  always #5 clk = ~clk;
  initial begin #1ms; $display("RESULT: FAIL, timeout"); $finish; end

  // 3. The model: what should come out? Written as simply as possible.
  int h0 = 0, h1 = 0, h2 = 0, h3 = 0;      // the last four samples
  int want, errors = 0, tests = 0;

  function int model(input int x);
    h3 = h2;  h2 = h1;  h1 = h0;  h0 = x;
    model = (h0 + h1 + h2 + h3) / 4;
  endfunction

  // 4. Send one sample and check the answer
  task send(input logic [7:0] x);
    in = x;  in_valid = 1;  want = model(x);
    @(negedge clk);
    tests++;
    if (out_valid !== 1 || out !== want) begin
      errors++;
      if (errors <= 5) $display("%0.0f ns: sample %0d gives %0d (valid %b), expected %0d", $realtime, x, out, out_valid, want);
    end
    in_valid = 0;  in = $urandom;            // rubbish that must be ignored
  endtask

  task pause(input int cycles);
    repeat (cycles) begin
      @(negedge clk);
      if (out_valid !== 0) begin errors++; $display("%0.0f ns: valid without a sample", $realtime); end
    end
  endtask

  // 5. The test itself
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    send(4);  send(8);  send(12);  send(16);         // easy numbers first
    repeat (5) send(255);                            // the largest sum
    repeat (5) send(0);
    pause(3);
    repeat (2000) begin                              // and now anything
      send($urandom);
      if ($urandom_range(3) == 0) pause($urandom_range(3));
    end
    $display("%0d tests, %0d errors", tests, errors);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
