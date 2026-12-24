module tb_delay_ram;
  localparam N = 1920;
  logic clk = 0, rst_n = 0;
  logic [7:0] d = 0, q, old [$];
  int errors = 0;

  delay_ram #(.N(N)) dut (.*);
  always #5ns clk = ~clk;

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    for (int n = 0; n < 3 * N; n++) begin
      d = $urandom; old.push_back(d);
      @(negedge clk);
      if (n >= N - 1) begin                  // before that, nobody looks at q
        if (q !== old[0]) begin
          errors++;
          if (errors < 5) $display("cycle %0d: q = %h, but it should be %h", n, q, old[0]);
        end
        void'(old.pop_front());
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
