// A big memory in URAM. The attribute tells Vivado which kind of memory we want.
module ram_ultra #(
  parameter W = 64, DEPTH = 16384
) (
  input  logic                     clk,
  input  logic                     we,
  input  logic [$clog2(DEPTH)-1:0] waddr, raddr,
  input  logic [W-1:0]             wdata,
  output logic [W-1:0]             rdata
);
  (* ram_style = "ultra" *) logic [W-1:0] mem [DEPTH];

  always_ff @(posedge clk) begin
    if (we) mem[waddr] <= wdata;
    rdata <= mem[raddr];
  end
endmodule
