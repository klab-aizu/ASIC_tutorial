// Turns a stream of pixels, line by line, into windows of 3x3 pixels.
// W = width of the image. Two memories keep the last two lines.
module window3 #(parameter W = 64) (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [7:0]  pixel,
  output logic        out_valid,         // the window is completely inside the image
  output logic [71:0] win                // top left in [7:0], then line by line, bottom right in [71:64]
);
  logic [7:0] line1 [0:W-1], line2 [0:W-1];      // the line above, and the one above that
  logic [7:0] above1, above2;
  logic [7:0] w [0:2][0:2];
  logic [$clog2(W)-1:0] x;
  logic [1:0] y;                                 // counts up to 2 and stays there

  assign above1 = line1[x];
  assign above2 = line2[x];

  always_ff @(posedge clk)
    if (in_valid) begin
      line1[x] <= pixel;                         // each column moves one line up
      line2[x] <= above1;
      for (int r = 0; r < 3; r++) begin          // the window moves one pixel to the right
        w[r][0] <= w[r][1];
        w[r][1] <= w[r][2];
      end
      w[0][2] <= above2;
      w[1][2] <= above1;
      w[2][2] <= pixel;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      x         <= 0;
      y         <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= in_valid && (x >= 2) && (y == 2);
      if (in_valid) begin
        x <= (x == W - 1) ? 0 : x + 1;
        if (x == W - 1 && y != 2) y <= y + 1;
      end
    end

  always_comb
    for (int r = 0; r < 3; r++)
      for (int c = 0; c < 3; c++) win[8*(3*r + c) +: 8] = w[r][c];
endmodule
