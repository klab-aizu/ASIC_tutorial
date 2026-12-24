// Writes gain and offset over AXI-Lite, then sends a packet through.
module tb_bright_axi;
  logic clk = 0, rst_n = 0;
  logic awvalid = 0, awready, wvalid = 0, wready, bvalid, bready = 1, arvalid = 0, arready, rvalid, rready = 1;
  logic [6:0]  awaddr = 0, araddr = 0;
  logic [31:0] wdata = 0, rdata, value;
  logic in_valid = 0, in_ready, in_last = 0, out_valid, out_ready = 1, out_last;
  logic [31:0] in_data = 0, out_data;
  int errors = 0, got = 0;

  bright_axi dut (.*);
  always #5ns clk = ~clk;

  task axi_write(input int addr, input int data);
    @(negedge clk) awaddr = addr; wdata = data; awvalid = 1; wvalid = 1;
    do @(posedge clk); while (!awready);
    @(negedge clk) awvalid = 0; wvalid = 0;
  endtask
  task axi_read(input int addr);
    @(negedge clk) araddr = addr; arvalid = 1;
    do @(posedge clk); while (!arready);
    @(negedge clk) arvalid = 0;
    while (!rvalid) @(negedge clk);
    value = rdata;
  endtask

  always @(posedge clk) if (out_valid && out_ready) begin
    // 100 * 24 / 16 - 30 = 120, 10 * 24 / 16 - 30 < 0, 200 * 24 / 16 - 30 > 255, 20 * 24 / 16 - 30 = 0
    if (out_data !== {8'd0, 8'd255, 8'd0, 8'd120} || out_last !== (got == 99)) errors++;
    got++;
  end

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    axi_read('h00); if (value !== 16) errors++;
    axi_write('h00, 24);
    axi_write('h04, -30);
    axi_read('h04); if (value !== -30) errors++;
    for (int i = 0; i < 100; i++) begin
      @(negedge clk) in_valid = 1; in_data = {8'd20, 8'd200, 8'd10, 8'd100}; in_last = (i == 99);
    end
    @(negedge clk) in_valid = 0;
    repeat (10) @(negedge clk);
    axi_read('h40); if (value !== 100 || got !== 100) errors++;
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
