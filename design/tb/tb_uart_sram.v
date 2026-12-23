`timescale 1ns/1ps
// Self-checking testbench. It behaves like a PC on the other end of the UART.
module tb_uart_sram;
  reg clk = 0, rst_n = 1, rxd = 1;
  real TCK = 20.0;                                  // 50 MHz clock
  real TBIT = 8680.0;                               // length of a bit on the PC side, 115200 baud
  initial begin
    if ($value$plusargs("tck=%f", TCK)) begin TBIT = 434 * TCK; $display("Clock period: %0.2f ns", TCK); end
    if ($value$plusargs("tbit=%f", TBIT)) $display("PC bit time: %0.0f ns", TBIT);
    forever #(TCK/2) clk = ~clk;
  end
  wire txd;
  integer errors = 0, nrx = 0, i;
  reg [7:0]  rxq [0:1023];                          // bytes received from the chip
  integer    rp = 0;
  reg [31:0] model [0:255];                         // expected memory contents
  reg        used [0:255];                          // words written so far
  reg [7:0]  a; reg [31:0] d;

`ifdef CHIP
  // The chip with pads. The routed netlist gets its power through the bond pads.
  wire clk_w = clk, rst_w = rst_n, rxd_w = rxd;
  `ifdef CHIP_GATE
  supply1 vccd, vdda; supply0 gnd;
  wire vddio = !$test$plusargs("no_vddio");
  uart_sram_chip dut (.clk(clk_w), .rst_n(rst_w), .rxd(rxd_w), .txd(txd),
    .pad_vccd1(vccd), .pad_vccd2(vccd), .pad_vddio(vddio), .pad_vdda(vdda),
    .pad_vssd1(gnd), .pad_vssd2(gnd), .pad_vssio(gnd), .pad_vssa(gnd));
  `else
  uart_sram_chip dut (.clk(clk_w), .rst_n(rst_w), .rxd(rxd_w), .txd(txd));
  `endif
`else
  uart_sram dut (.clk(clk), .rst_n(rst_n), .rxd(rxd), .txd(txd));
`endif

  // receive bytes from txd
  reg [7:0] b; integer k;
  initial forever begin
    @(negedge txd); #(TBIT/2);
    if (txd === 1'b0) begin
      for (k = 0; k < 8; k = k + 1) begin #(TBIT) b[k] = txd; end
      #(TBIT) if (txd !== 1'b1) fail("bad stop bit on txd");
      rxq[nrx] = b; nrx = nrx + 1;
    end
  end

  task fail(input [8*40-1:0] msg); begin errors = errors + 1; $display("[%0t] ERROR: %0s", $time, msg); end endtask
  task send(input [7:0] c, input stop); integer j; begin
    rxd = 0; #(TBIT); for (j = 0; j < 8; j = j + 1) begin rxd = c[j]; #(TBIT); end
    rxd = stop; #(TBIT); rxd = 1; if (!stop) #(TBIT);
  end endtask
  task expect_byte(input [7:0] c); integer t; begin
    t = 0; while (nrx == rp && t < 30) begin #(TBIT); t = t + 1; end
    if (nrx == rp) fail("no reply");
    else begin
      if (rxq[rp] !== c) begin fail("wrong reply"); $display("   got %h, expected %h", rxq[rp], c); end
      rp = rp + 1;
    end
  end endtask
  task write(input [7:0] ad, input [31:0] da); begin
    send("W", 1); send(ad, 1); send(da[7:0], 1); send(da[15:8], 1); send(da[23:16], 1); send(da[31:24], 1);
    model[ad] = da; used[ad] = 1; expect_byte("K");
  end endtask
  task read(input [7:0] ad); reg [31:0] e; begin
    e = model[ad]; send("R", 1); send(ad, 1);
    expect_byte(e[7:0]); expect_byte(e[15:8]); expect_byte(e[23:16]); expect_byte(e[31:24]);
  end endtask

  initial begin
    for (i = 0; i < 256; i = i + 1) used[i] = 0;
    #3 rst_n = 0; #(5*TCK) rst_n = 1; #(5*TCK);
    write(8'h00, 32'hDEADBEEF); read(8'h00);
    write(8'hFF, 32'h12345678); read(8'hFF); read(8'h00);     // first and last word
    for (i = 0; i < 8; i = i + 1) write(8'h01 << i, 32'h1 << (4*i));   // every address bit
    for (i = 0; i < 8; i = i + 1) read(8'h01 << i);
    write(8'h00, 32'h00000000); read(8'h00);                  // overwrite
    for (i = 0; i < 8; i = i + 1) begin a = $random; d = $random; write(a, d); read(a); end
    send("X", 1); expect_byte("?");                           // unknown command
    send("R", 0); expect_byte("?");                           // bad stop bit
    read(8'hFF);                                              // still alive afterwards
    // Read back every word again. This catches two addresses that share one word.
    for (i = 0; i < 256; i = i + 1) if (used[i]) read(i[7:0]);
    #(15*TBIT) if (nrx != rp) fail("extra bytes on txd");
    if (errors == 0) $display("RESULT: PASS (%0d reply bytes checked)", rp);
    else             $display("RESULT: FAIL (%0d errors)", errors);
    $finish;
  end
endmodule
