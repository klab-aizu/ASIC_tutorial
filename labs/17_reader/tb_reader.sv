// Sends 200 pictures as two packets, with pauses on both sides, and compares each digit with the model.
// Vivado finds pictures.txt because it is in the project as a simulation file.
module tb_reader;
  logic clk = 0, rst_n = 0;
  logic awvalid = 0, awready, wvalid = 0, wready, bvalid, bready = 1, arvalid = 0, arready, rvalid, rready = 1;
  logic [6:0]  awaddr = 0, araddr = 0;
  logic [31:0] wdata = 0, rdata;
  logic in_valid = 0, in_ready, in_last = 0, out_valid, out_ready = 0, out_last;
  logic [7:0] in_data = 0, out_data;
  logic [7:0] data [200*197];                 // 196 pixels and the answer, 200 times
  int errors = 0, got = 0;

  reader_axi dut (.*);
  always #5ns clk = ~clk;

  task axi_write(input int addr, input int value);
    @(negedge clk) awaddr = addr; wdata = value; awvalid = 1; wvalid = 1;
    do @(posedge clk); while (!awready);
    @(negedge clk) awvalid = 0; wvalid = 0;
  endtask
  task axi_read(input int addr, input string name);
    @(negedge clk) araddr = addr; arvalid = 1;
    do @(posedge clk); while (!arready);
    @(negedge clk) arvalid = 0;
    while (!rvalid) @(negedge clk);
    $display("%s: %0d", name, rdata);
  endtask

  always @(negedge clk) out_ready = ($urandom_range(99) == 0) || (got < 100);
  always @(posedge clk) if (out_valid && out_ready) begin
    if (out_data !== data[197*got + 196]) begin
      errors++; $display("picture %0d: got %0d, the model says %0d", got, out_data, data[197*got + 196]);
    end
    if (out_last !== (got % 100 == 99)) errors++;
    got++;
  end

  initial begin
    $readmemh("pictures.txt", data);
    repeat (3) @(negedge clk);
    rst_n = 1;
    for (int packet = 0; packet < 2; packet++) begin
      axi_write('h00, 100);                   // 100 pictures in a packet
      repeat (3) @(negedge clk);
      for (int p = 100 * packet; p < 100 * packet + 100; p++)
        for (int i = 0; i < 196; i++) begin
          in_valid = 1; in_data = data[197*p + i]; in_last = (p % 100 == 99) && (i == 195);
          do @(posedge clk); while (!in_ready);
          @(negedge clk) in_valid = 0;
        end
      while (got < 100 * packet + 100) @(negedge clk);
      repeat (2) @(negedge clk);
      axi_read('h40, "pictures finished");
      axi_read('h44, "cycles");
      axi_read('h48, "cycles in which a pixel waited");
      axi_read('h4C, "cycles in which the circuit waited");
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
  initial #20ms begin $display("RESULT: FAIL, nothing happens any more"); $finish; end
endmodule
