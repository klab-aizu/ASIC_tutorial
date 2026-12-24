// A memory with one port, like the ready-made SRAM blocks. In each cycle it writes or reads.
// The data comes one clock edge after the address.
module ram #(parameter W = 8, N = 16) (
  input  logic                 clk,
  input  logic                 en,       // 0: do nothing
  input  logic                 we,       // 1: write, 0: read
  input  logic [$clog2(N)-1:0] addr,
  input  logic [W-1:0]         wdata,
  output logic [W-1:0]         rdata
);
  logic [W-1:0] mem [0:N-1];

  always_ff @(posedge clk)
    if (en) begin
      if (we) mem[addr] <= wdata;
      else    rdata     <= mem[addr];
    end
endmodule
