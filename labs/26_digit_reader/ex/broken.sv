// Exercise 3: the digit reader with four bugs. window3, the two ROMs and argmax are correct.
// needs: ../../25_architecture/window3.sv ../../25_architecture/kernels.sv ../../25_architecture/weight_rom.sv ../argmax.sv
module broken (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [3:0] result
);
  logic       c_valid, c_ready, p_valid, p_ready, s_valid;
  logic [7:0] c_data, p_data;
  logic signed [16:0] s_data;

  conv_b     conv (.clk, .rst_n, .in_valid, .in_ready, .pixel,
                   .out_valid(c_valid), .out_ready(c_ready), .out(c_data));
  pool_b     pool (.clk, .rst_n, .in_valid(c_valid), .in_ready(c_ready), .value(c_data),
                   .out_valid(p_valid), .out_ready(p_ready), .out(p_data));
  dense_b    full (.clk, .rst_n, .in_valid(p_valid), .in_ready(p_ready), .x(p_data),
                   .out_valid(s_valid), .score(s_data));
  argmax     pick (.clk, .rst_n, .in_valid(s_valid), .score(s_data), .out_valid, .digit(result));
endmodule
module conv_b (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] pixel,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [7:0] out
);
  logic [71:0] win, kernel;
  logic        fresh, waiting, have;             // is there a window that still needs work?
  logic [1:0]  k;                                // the kernel that works on it
  logic        step, v1, v2;
  logic signed [13:0] bias, bias2;
  logic signed [16:0] p [0:8];
  logic signed [18:0] r0, r1, r2;
  logic signed [20:0] sum;

  window3 window (.clk, .rst_n, .in_valid(in_valid && in_ready), .pixel, .out_valid(fresh), .win);
  kernels rom (.k, .kernel, .bias);

  assign step     = !out_valid || out_ready;     // if the last value can't leave, everything stands still
  assign have     = fresh || waiting;
  assign in_ready = !have || (step && k == 3);   // the next pixel would move the window

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      waiting           <= 0;
      k                 <= 0;
      {out_valid, v2, v1} <= 0;
    end else begin
      waiting <= have && !(step && k == 3);
      if (have && step) k <= k + 1;
      if (step) {out_valid, v2, v1} <= {v2, v1, have};
    end

  always_ff @(posedge clk)
    if (step) begin
      for (int n = 0; n < 9; n++)                                              // stage 1
        p[n] <= $signed({1'b0, win[8*n +: 8]}) * $signed(kernel[8*n +: 8]);
      r0    <= p[0] + p[1] + p[2];                                             // stage 2
      r1    <= p[3] + p[4] + p[5];
      r2    <= p[6] + p[7] + p[8];
      bias2 <= bias;
      out   <= (sum < 0) ? 0 : (sum > 255) ? 255 : sum[7:0];                   // stage 3
    end
  assign sum = (r0 + r1 + r2 + bias2) >>> 8;
endmodule
module pool_b #(parameter B = 8) (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [B-1:0] value,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [B-1:0] out
);
  logic [B-1:0] best [0:23];               // 6 pairs with 4 channels: the larger one of each pair in the upper line
  logic [B-1:0] left [0:3];
  logic [B-1:0] pair, above;
  logic [1:0] c;                         // channel
  logic [3:0] x;                         // column, 0 to 11
  logic       lower, take, last;
  logic [4:0] place;

  assign in_ready = !out_valid || out_ready;
  assign take     = in_valid && in_ready;
  assign place    = {x[3:1], c};
  assign pair     = (left[c] > value) ? left[c] : value;
  assign above    = best[place];
  assign last     = (c == 3) && (x == 11);

  always_ff @(posedge clk)
    if (in_valid) begin
      if (!x[0])       left[c] <= value;
      else if (!lower) best[place] <= pair;
      else             out <= (above > pair) ? above : pair;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {x, c}    <= 0;
      lower     <= 0;
      out_valid <= 0;
    end else begin
      if (in_ready) out_valid <= in_valid && lower && x[0];
      if (take) begin
        {x, c} <= last ? 0 : {x, c} + 1;
        if (last) lower <= !lower;
      end
    end
endmodule
module dense_b (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic        [7:0]  x,
  output logic               out_valid,
  output logic signed [16:0] score
);
  logic        [39:0] w;
  logic        [79:0] bias;
  logic        [7:0]  n;                 // number of the value, 0 to 143
  logic        [3:0]  d;                 // number of the digit, 0 to 9
  logic signed [16:0] y [0:9], next;     // the sum that is needed next is always y[0]
  logic signed [3:0]  wr;
  logic signed [7:0]  br;
  logic        [7:0]  xr;
  logic               valid, first, last;

  weight_rom rom (.n, .w, .bias);
  assign in_ready = (d == 9);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      d         <= 0;
      valid     <= 0;
      out_valid <= 0;
    end else begin
      valid     <= in_valid;
      out_valid <= valid && last;
      if (in_valid) begin
        d <= (d == 9) ? 0 : d + 1;
        if (d == 9) n <= n + 1;
      end
    end

  always_ff @(posedge clk) begin
    if (in_valid) begin                  // stage 1: fetch the weight
      wr    <= w[4*d +: 4];
      br    <= bias[8*d +: 8];
      xr    <= x;
      first <= (n == 0);
      last  <= (n == 143);
    end
    if (valid) begin                     // stage 2: multiply and add
      y[9] <= next;
      for (int i = 0; i < 9; i++) y[i] <= y[i+1];
    end
  end
  assign next  = (first ? br : y[0]) + wr * $signed(xr);
  assign score = y[9];
endmodule
