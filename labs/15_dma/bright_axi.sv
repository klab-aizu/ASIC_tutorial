// bright (session 14) with registers for the processor:
//   0x00 gain (16 = 1.0)   0x04 offset (-255 to 255)   0x40 number of words that have gone through
module bright_axi #(
  parameter LANES = 4
) (
  input  logic        clk, rst_n,
  input  logic        awvalid, wvalid, bready,
  output logic        awready, wready, bvalid,
  input  logic [6:0]  awaddr,
  input  logic [31:0] wdata,
  input  logic        arvalid, rready,
  output logic        arready, rvalid,
  input  logic [6:0]  araddr,
  output logic [31:0] rdata,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic [8*LANES-1:0] in_data,
  input  logic               in_last,
  output logic               out_valid,
  input  logic               out_ready,
  output logic [8*LANES-1:0] out_data,
  output logic               out_last
);
  logic [63:0] set;
  logic [31:0] words;

  axil_regs #(.N_SET(2), .N_GET(1), .START({32'd0, 32'd16})) regs (.*, .written(), .get(words));

  bright #(.LANES(LANES)) bright (.*, .gain(set[7:0]), .offset(set[40:32]));

  always_ff @(posedge clk)
    if (!rst_n) words <= 0;
    else if (out_valid && out_ready) words <= words + 1;
endmodule
