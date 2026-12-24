module tb_ram;
  logic clk = 0, we = 0;
  logic [9:0] waddr = 0, raddr = 0;
  logic [7:0] wdata = 0, r_async, r_sync, model [1024], want;
  int errors = 0;

  ram_async u_async (.rdata(r_async), .*);
  ram_sync  u_sync  (.rdata(r_sync), .*);
  always #5ns clk = ~clk;

  initial begin
    // fill the memory
    for (int i = 0; i < 1024; i++) begin
      @(negedge clk) we = 1; waddr = i; wdata = $urandom; model[i] = wdata;
    end
    @(negedge clk) we = 0;
    // read random addresses: ram_async answers in the same cycle, ram_sync after the next clock edge
    repeat (2000) begin
      raddr = $urandom; want = model[raddr];
      #1ns if (r_async !== want) errors++;
      @(negedge clk) if (r_sync !== want) errors++;
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
