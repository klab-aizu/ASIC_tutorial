// Does what the processor will do: write a and b, start, wait, read the result.
module tb_gcd_axi;
  logic clk = 0, rst_n = 0;
  logic awvalid = 0, awready, wvalid = 0, wready, bvalid, bready = 0;
  logic arvalid = 0, arready, rvalid, rready = 0;
  logic [5:0]  awaddr = 0, araddr = 0;
  logic [31:0] wdata = 0, rdata, value;
  int errors = 0, x, y, want;

  gcd_axi dut (.*);
  always #5ns clk = ~clk;

  // address and data may come at different times, and the answer may have to wait
  task axi_write(input int addr, input int data);
    @(negedge clk);
    fork
      begin repeat ($urandom_range(3)) @(negedge clk); awaddr = addr; awvalid = 1; do @(posedge clk); while (!awready); @(negedge clk) awvalid = 0; end
      begin repeat ($urandom_range(3)) @(negedge clk); wdata  = data; wvalid  = 1; do @(posedge clk); while (!wready);  @(negedge clk) wvalid  = 0; end
      begin repeat ($urandom_range(6)) @(negedge clk); bready = 1; do @(posedge clk); while (!bvalid); @(negedge clk) bready = 0; end
    join
  endtask
  task axi_read(input int addr, output logic [31:0] data);
    @(negedge clk);
    fork
      begin araddr = addr; arvalid = 1; do @(posedge clk); while (!arready); @(negedge clk) arvalid = 0; end
      begin repeat ($urandom_range(4)) @(negedge clk); rready = 1; do @(posedge clk); while (!rvalid); data = rdata; @(negedge clk) rready = 0; end
    join
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    repeat (50) begin
      x = $urandom_range(300, 1) * 6; y = $urandom_range(300, 1) * 4;
      axi_write('h04, x);
      axi_write('h08, y);
      axi_write('h00, 1);
      do axi_read('h00, value); while (value[0] !== 1);
      axi_read('h0C, value);
      want = x;
      while (y != 0) begin int r; r = want % y; want = y; y = r; end
      if (value !== want) begin errors++; $display("the result is %0d, but it should be %0d", value, want); end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
  initial #5ms begin $display("RESULT: FAIL, nothing happens any more"); $finish; end
endmodule
