// Exercise 2: a register file for a processor. It has 8 registers with 16 bits.
//  - Register 0 always reads as 0, and writing to it does nothing.
//  - If a register is written and read in the same cycle, the read port gives the new value.
// Reading takes no clock edge.
module regfile_bypass (
  input  logic        clk,
  input  logic        we,
  input  logic [2:0]  waddr,
  input  logic [15:0] wdata,
  input  logic [2:0]  raddr1, raddr2,
  output logic [15:0] rdata1, rdata2
);
  logic [15:0] mem [0:7];

  always_ff @(posedge clk)
    if (we) mem[waddr] <= wdata;

  assign rdata1 = mem[raddr1];   // TODO: register 0, and reading while writing
  assign rdata2 = mem[raddr2];
endmodule
