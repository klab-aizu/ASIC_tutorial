// Checks the new register 0x08. 0: as before. Any other value t: a pixel from t upwards becomes 255, the others 0.
module tb_threshold;
  logic clk = 0, rst_n = 0;
  logic awvalid = 0, awready, wvalid = 0, wready, bvalid, bready = 1, arvalid = 0, arready, rvalid, rready = 1;
  logic [6:0]  awaddr = 0, araddr = 0;
  logic [31:0] wdata = 0, rdata;
  logic in_valid = 0, in_ready, in_last = 0, out_valid, out_ready = 0, out_last;
  logic [31:0] in_data = 0, out_data;
  logic [32:0] want [$], first;
  int errors = 0, got = 0, t = 0;

  bright_axi dut (.*);
  always #5ns clk = ~clk;

  task axi_write(input int addr, input int data);
    @(negedge clk) awaddr = addr; wdata = data; awvalid = 1; wvalid = 1;
    do @(posedge clk); while (!awready);
    @(negedge clk) awvalid = 0; wvalid = 0;
  endtask
  function logic [7:0] model(input logic [7:0] x);     // gain 1.5, offset -30
    int v;
    v = x * 24 / 16; v = v - 30; v = v < 0 ? 0 : v > 255 ? 255 : v;
    return (t == 0) ? v : (v >= t) ? 255 : 0;
  endfunction

  always @(negedge clk) out_ready = ($urandom_range(2) != 0);
  always @(posedge clk) if (rst_n && out_valid && out_ready) begin
    first = want.pop_front();
    got++;
    if ({out_last, out_data} !== first) begin
      errors++; if (errors <= 3) $display("threshold %0d: got %h, but it should be %h", t, {out_last, out_data}, first);
    end
  end

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    axi_write('h00, 24);
    axi_write('h04, -30);
    for (int round = 0; round < 4; round++) begin
      t = (round == 0) ? 0 : (round == 1) ? 128 : (round == 2) ? 1 : 255;
      axi_write('h08, t);
      for (int i = 0; i < 100; i++) begin
        in_valid = 1; in_data = $urandom; in_last = (i == 99);
        want.push_back({in_last, model(in_data[31:24]), model(in_data[23:16]), model(in_data[15:8]), model(in_data[7:0])});
        do @(posedge clk); while (!in_ready);
        @(negedge clk) in_valid = 0;
      end
      repeat (30) @(negedge clk);
    end
    if (got != 400) errors++;
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
