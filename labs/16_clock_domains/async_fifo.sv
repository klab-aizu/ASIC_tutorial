// needs: sync2.sv
// A FIFO between two clocks. DEPTH must be a power of two.
module async_fifo #(parameter W = 8, DEPTH = 8) (
  input  logic         wclk, wrst_n,
  input  logic         in_valid,
  output logic         in_ready,
  input  logic [W-1:0] in_data,

  input  logic         rclk, rrst_n,
  output logic         out_valid,
  input  logic         out_ready,
  output logic [W-1:0] out_data
);
  localparam A = $clog2(DEPTH);
  logic [W-1:0] mem [0:DEPTH-1];
  logic [A:0] wbin, wgray, wnext, rbin, rgray, rnext;
  logic [A:0] rgray_w, wgray_r;                // the pointers, seen from the other side

  // ---- write side, clock wclk ----
  assign in_ready = (wgray != {~rgray_w[A:A-1], rgray_w[A-2:0]});
  assign wnext    = wbin + (in_valid && in_ready);
  always_ff @(posedge wclk or negedge wrst_n)
    if (!wrst_n) begin
      wbin  <= 0;
      wgray <= 0;
    end else begin
      wbin  <= wnext;
      wgray <= wnext ^ (wnext >> 1);
    end
  always_ff @(posedge wclk)
    if (in_valid && in_ready) mem[wbin[A-1:0]] <= in_data;

  // ---- read side, clock rclk ----
  assign out_valid = (rgray != wgray_r);
  assign out_data  = mem[rbin[A-1:0]];
  assign rnext     = rbin + (out_valid && out_ready);
  always_ff @(posedge rclk or negedge rrst_n)
    if (!rrst_n) begin
      rbin  <= 0;
      rgray <= 0;
    end else begin
      rbin  <= rnext;
      rgray <= rnext ^ (rnext >> 1);
    end

  // ---- only these wires cross, and only as Gray code ----
  for (genvar i = 0; i <= A; i++) begin : pointer
    sync2 to_w (.clk(wclk), .rst_n(wrst_n), .in(rgray[i]), .out(rgray_w[i]));
    sync2 to_r (.clk(rclk), .rst_n(rrst_n), .in(wgray[i]), .out(wgray_r[i]));
  end
endmodule
