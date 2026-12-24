// Turns a stream of pixels, line by line, into windows of 3x3 pixels, as in session 23.
// New: B, the number of bits of a pixel, and H, the height of the picture. After the last line it starts again with the next picture.
module window3 #(parameter W = 14, H = 14, B = 8) (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [B-1:0] pixel,
  output logic        out_valid,         // the window is completely inside the image
  output logic [9*B-1:0] win             // top left in the lowest bits, then line by line
);
  logic [B-1:0] line1 [0:W-1], line2 [0:W-1];      // the line above, and the one above that
  logic [B-1:0] above1, above2;
  logic [B-1:0] w [0:2][0:2];
  logic [$clog2(W)-1:0] x;
  logic [$clog2(H)-1:0] y;

  assign above1 = line1[x];
  assign above2 = line2[x];

  always_ff @(posedge clk)
    if (in_valid) begin
      line1[x] <= pixel;
      line2[x] <= above1;
      for (int r = 0; r < 3; r++) begin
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
      out_valid <= in_valid && (x >= 2) && (y >= 2);
      if (in_valid) begin
        x <= (x == W - 1) ? 0 : x + 1;
        if (x == W - 1) y <= (y == H - 1) ? 0 : y + 1;
      end
    end

  always_comb
    for (int r = 0; r < 3; r++)
      for (int c = 0; c < 3; c++) win[B*(3*r + c) +: B] = w[r][c];
endmodule
