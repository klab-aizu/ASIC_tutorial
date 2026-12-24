// Sends 0, 1, 2, 3, ... through the FIFO and checks what comes out.
module tb_fifo;
  logic clk = 0, rst_n = 0;
  logic in_valid = 0, in_ready, out_valid, out_ready = 0;
  logic [15:0] in_data = 0, out_data, want = 0;
  int errors = 0, was_full = 0, was_empty = 0;

  fifo dut (.*);
  always #5ns clk = ~clk;

  always @(posedge clk) if (rst_n) begin
    if (in_valid && in_ready) in_data <= in_data + 1;
    if (out_valid && out_ready) begin
      if (out_data !== want) errors++;
      want <= out_data + 1;
    end
    if (!out_valid)      was_empty++;
    if (dut.count == 16) was_full++;
  end

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    for (int n = 0; n < 10_000; n++) begin
      @(negedge clk);
      in_valid  = ($urandom_range(99) < 50);      // 50 % of the cycles
      out_ready = ($urandom_range(99) < 75);      // 75 % of the cycles
    end
    $display("full in %0d cycles, empty in %0d cycles", was_full, was_empty);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
