// A memory that is cleared by the reset. Don't do this.
module ram_rst #(
  parameter W = 8, DEPTH = 1024
) (
  input  logic                     clk, rst_n,
  input  logic                     we,
  input  logic [$clog2(DEPTH)-1:0] waddr, raddr,
  input  logic [W-1:0]             wdata,
  output logic [W-1:0]             rdata
);
  logic [W-1:0] mem [DEPTH];

  always_ff @(posedge clk)
    if (!rst_n) begin
      for (int i = 0; i < DEPTH; i++) mem[i] <= 0;
      rdata <= 0;
    end else begin
      if (we) mem[waddr] <= wdata;
      rdata <= mem[raddr];
    end
endmodule
