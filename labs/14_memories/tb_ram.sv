module tb_ram;
  logic clk = 0, en = 0, we = 0;
  logic [3:0] addr = 0;
  logic [7:0] wdata = 0, rdata;
  ram dut (.*);
  always #5 clk = ~clk;
  task show(input string what);
    #2 $display("%3.0f ns   en %b  we %b  addr %2d  wdata %3d | rdata %3d   %s", $realtime, en, we, addr, wdata, rdata, what);
  endtask
  initial begin
    @(negedge clk);  en = 1;  we = 1;  addr = 3;  wdata = 33;  show("write 33 to address 3");
    @(negedge clk);  addr = 4;  wdata = 44;                    show("write 44 to address 4");
    @(negedge clk);  we = 0;  addr = 3;  wdata = 0;            show("ask for address 3");
    @(negedge clk);  addr = 4;                                 show("ask for address 4, the answer from 3 is here");
    @(negedge clk);  en = 0;  addr = 0;                        show("ask for nothing, the answer from 4 is here");
    @(negedge clk);                                            show("rdata keeps its value");
    $finish;
  end
endmodule
