// The plugs for the block design: one AXI-Lite port and two AXI-Streams
module bright_top #(
  parameter LANES = 4
) (
  input  wire        aclk, aresetn,
  // AXI-Lite: the registers
  input  wire [6:0]  s_axi_awaddr,
  input  wire        s_axi_awvalid,
  output wire        s_axi_awready,
  input  wire [31:0] s_axi_wdata,
  input  wire [3:0]  s_axi_wstrb,
  input  wire        s_axi_wvalid,
  output wire        s_axi_wready,
  output wire [1:0]  s_axi_bresp,
  output wire        s_axi_bvalid,
  input  wire        s_axi_bready,
  input  wire [6:0]  s_axi_araddr,
  input  wire        s_axi_arvalid,
  output wire        s_axi_arready,
  output wire [31:0] s_axi_rdata,
  output wire [1:0]  s_axi_rresp,
  output wire        s_axi_rvalid,
  input  wire        s_axi_rready,
  // AXI-Stream: pixels in
  input  wire [8*LANES-1:0] s_axis_tdata,
  input  wire        s_axis_tlast,
  input  wire        s_axis_tvalid,
  output wire        s_axis_tready,
  // AXI-Stream: pixels out
  output wire [8*LANES-1:0] m_axis_tdata,
  output wire [LANES-1:0] m_axis_tkeep,
  output wire        m_axis_tlast,
  output wire        m_axis_tvalid,
  input  wire        m_axis_tready
);
  assign s_axi_bresp = 2'b00;
  assign s_axi_rresp = 2'b00;
  assign m_axis_tkeep = {LANES{1'b1}};        // all bytes are valid

  bright_axi #(.LANES(LANES)) bright_axi (
    .clk(aclk), .rst_n(aresetn),
    .awvalid(s_axi_awvalid), .awready(s_axi_awready), .awaddr(s_axi_awaddr),
    .wvalid(s_axi_wvalid), .wready(s_axi_wready), .wdata(s_axi_wdata),
    .bvalid(s_axi_bvalid), .bready(s_axi_bready),
    .arvalid(s_axi_arvalid), .arready(s_axi_arready), .araddr(s_axi_araddr),
    .rvalid(s_axi_rvalid), .rready(s_axi_rready), .rdata(s_axi_rdata),
    .in_valid(s_axis_tvalid), .in_ready(s_axis_tready), .in_data(s_axis_tdata), .in_last(s_axis_tlast),
    .out_valid(m_axis_tvalid), .out_ready(m_axis_tready), .out_data(m_axis_tdata), .out_last(m_axis_tlast)
  );
endmodule
