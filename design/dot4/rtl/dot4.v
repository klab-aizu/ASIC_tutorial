// A small vector engine. It multiplies two lists of signed bytes and adds the products.
//   1. load:  wr_valid sends one byte per cycle, wr_sel says into which RAM (0 = x, 1 = w)
//   2. start: reads len+1 words from both RAMs, four bytes each, and adds up x*w
//   3. done:  one cycle, together with the result
module dot4 (
  input  wire        clk, rst_n,
  input  wire        clear,                 // both write addresses back to 0
  input  wire        wr_valid, wr_sel,
  input  wire [7:0]  wr_data,
  input  wire        start,
  input  wire [7:0]  len,                   // number of words, minus one
  output reg         busy, done,
  output reg  [25:0] result
);
  // four bytes make one word, the first byte goes into bits 7:0
  reg [31:0] word;
  reg [1:0]  nbyte;
  reg        wr_full, full_sel;
  reg [7:0]  wa_x, wa_w;

  // read side
  reg [7:0]  ra, last;
  reg        reading;
  reg [4:0]  v;                             // one bit for each step of the pipeline

  // The RAMs take their inputs at the rising edge, so these are all registers
  reg        csb_x, csb_w, web;
  reg [7:0]  a_x, a_w;
  reg [31:0] din;
  wire [31:0] dx, dw;

  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      word <= 0; nbyte <= 0; wr_full <= 0; full_sel <= 0; wa_x <= 0; wa_w <= 0;
      ra <= 0; last <= 0; reading <= 0; v <= 0; busy <= 0; done <= 0;
      csb_x <= 1; csb_w <= 1; web <= 1; a_x <= 0; a_w <= 0; din <= 0;
    end else begin
      // collect bytes
      wr_full <= 0;
      if (clear) begin nbyte <= 0; wa_x <= 0; wa_w <= 0; end
      else if (wr_valid) begin
        word <= {wr_data, word[31:8]}; nbyte <= nbyte + 1'b1;
        full_sel <= wr_sel; wr_full <= (nbyte == 3);
      end
      // drive the RAMs
      csb_x <= 1; csb_w <= 1; web <= 1;
      if (wr_full) begin
        web <= 0; din <= word;
        if (full_sel) begin csb_w <= 0; a_w <= wa_w; wa_w <= wa_w + 1'b1; end
        else          begin csb_x <= 0; a_x <= wa_x; wa_x <= wa_x + 1'b1; end
      end else if (reading) begin
        csb_x <= 0; csb_w <= 0; a_x <= ra; a_w <= ra; ra <= ra + 1'b1;
        if (ra == last) reading <= 0;
      end
      if (start && !busy) begin busy <= 1; reading <= 1; ra <= 0; last <= len; end
      v <= {v[3:0], reading & !wr_full};
      done <= v[4] & !v[3];
      if (v[4] & !v[3]) busy <= 0;
    end

  sky130_sram_1kbyte_1rw1r_32x256_8 u_ram_x (
    .clk0(clk), .csb0(csb_x), .web0(web), .wmask0(4'hF), .addr0(a_x), .din0(din), .dout0(dx),
    .clk1(1'b0), .csb1(1'b1), .addr1(8'h0), .dout1());
  sky130_sram_1kbyte_1rw1r_32x256_8 u_ram_w (
    .clk0(clk), .csb0(csb_w), .web0(web), .wmask0(4'hF), .addr0(a_w), .din0(din), .dout0(dw),
    .clk1(1'b0), .csb1(1'b1), .addr1(8'h0), .dout1());

  // the calculation: store, multiply, add, accumulate
  reg [31:0] qx, qw;
  reg signed [15:0] p0, p1, p2, p3;
  reg signed [17:0] s;
  always @(posedge clk) begin
    qx <= dx; qw <= dw;
    p0 <= $signed(qx[7:0])   * $signed(qw[7:0]);
    p1 <= $signed(qx[15:8])  * $signed(qw[15:8]);
    p2 <= $signed(qx[23:16]) * $signed(qw[23:16]);
    p3 <= $signed(qx[31:24]) * $signed(qw[31:24]);
    s  <= (p0 + p1) + (p2 + p3);
  end
  always @(posedge clk or negedge rst_n)
    if (!rst_n) result <= 0;
    else if (start && !busy) result <= 0;
    else if (v[4]) result <= result + {{8{s[17]}}, s};
endmodule
