module tb_delay_valid;
  localparam N = 256;
  logic clk = 0, rst_n = 0;
  logic [7:0] d = 0, q, old [$];
  int errors = 0;

  delay_valid #(.N(N)) dut (.*);
  always #5ns clk = ~clk;

  initial begin
    repeat (5) begin                         // five resets, at different times
      rst_n = 0; d = $urandom;
      repeat (1 + $urandom_range(3)) @(negedge clk);
      old.delete(); repeat (N) old.push_back(0);
      rst_n = 1;
      repeat (N + $urandom_range(400)) begin
        d = $urandom; old.push_back(d); void'(old.pop_front());
        @(negedge clk);
        if (q !== old[0]) begin
          errors++;
          if (errors < 5) $display("%0t: q = %h, but it should be %h", $time, q, old[0]);
        end
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
