// Checks the new register 0x10: how many cycles did the last calculation take?
module tb_cycles;
  logic clk = 0, rst_n = 0;
  logic awvalid = 0, awready, wvalid = 0, wready, bvalid, bready = 1, arvalid = 0, arready, rvalid, rready = 1;
  logic [5:0]  awaddr = 0, araddr = 0;
  logic [31:0] wdata = 0, rdata, value;
  int errors = 0;

  gcd_axi dut (.*);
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
  task test(input int a, input int b, input int want);
    axi_write('h04, a);
    axi_write('h08, b);
    axi_write('h00, 1);
    do axi_read('h00); while (value[0] !== 1);
    repeat (5) @(negedge clk);
    axi_read('h10);
    $display("a = %0d, b = %0d: got %0d cycles, it should be %0d", a, b, value, want);
    if (value !== want) errors++;
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    test(5, 5, 2);
    test(48, 36, 5);
    test(1000, 1, 1001);
    test(48, 36, 5);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
