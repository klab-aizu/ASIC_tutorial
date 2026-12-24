// needs: ../25_architecture/window3.sv ../25_architecture/kernels.sv kernels_small.sv
// The first layer with three multipliers. Each kernel takes three cycles, one for each line of the window.
// PB, KB: bits of a pixel and of a kernel number. SMALL = 1 takes the numbers of the small version.
module conv_three #(parameter SMALL = 0, PB = SMALL ? 4 : 8, KB = SMALL ? 5 : 8) (
  input  logic          clk, rst_n,
  input  logic          in_valid,
  output logic          in_ready,
  input  logic [PB-1:0] pixel,
  output logic          out_valid,
  input  logic          out_ready,
  output logic [PB-1:0] out
);
  localparam SHIFT = SMALL ? 5 : 8, S = PB + KB + 5;       // S: bits of the sum
  logic [9*PB-1:0] win;
  logic [9*KB-1:0] kernel;
  logic            fresh, waiting, have, step, last;
  logic [1:0]      k, line;                                // kernel 0 to 3, line 0 to 2
  logic            v1, first1, last1, v2;
  logic signed [13:0] bias, bias1;
  logic signed [PB+KB:0] p [0:2];
  logic signed [S-1:0] sum, high;

  window3 #(.B(PB)) window (.clk, .rst_n, .in_valid(in_valid && in_ready), .pixel, .out_valid(fresh), .win);
  generate
    if (SMALL) begin : g_small
      logic signed [6:0] b;
      kernels_small rom (.k, .kernel, .bias(b));
      assign bias = b;
    end else begin : g_full
      kernels rom (.k, .kernel, .bias);
    end
  endgenerate

  assign step     = !out_valid || out_ready;
  assign have     = fresh || waiting;
  assign last     = (k == 3) && (line == 2);
  assign in_ready = !have || (step && last);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      waiting             <= 0;
      {k, line}           <= 0;
      {out_valid, v2, v1} <= 0;
    end else begin
      waiting <= have && !(step && last);
      if (have && step) begin
        line <= (line == 2) ? 0 : line + 1;
        if (line == 2) k <= k + 1;
      end
      if (step) {out_valid, v2, v1} <= {v2, v1 && last1, have};
    end

  always_ff @(posedge clk)
    if (step) begin
      for (int c = 0; c < 3; c++)                                              // stage 1: three products
        p[c] <= $signed({1'b0, win[PB*(3*line + c) +: PB]}) * $signed(kernel[KB*(3*line + c) +: KB]);
      bias1  <= bias;
      first1 <= (line == 0);
      last1  <= (line == 2);
      if (v1) sum <= (first1 ? bias1 : sum) + p[0] + p[1] + p[2];              // stage 2: add them up
      out <= (high < 0) ? 0 : (high > 2**PB - 1) ? 2**PB - 1 : high[PB-1:0];   // stage 3: shift and limit
    end
  assign high = sum >>> SHIFT;
endmodule
