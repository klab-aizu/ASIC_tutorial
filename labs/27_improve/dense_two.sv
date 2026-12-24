// needs: ../25_architecture/weight_rom.sv weight_rom_small.sv
// The second layer with two multipliers: five cycles for each value.
// Two sums are finished at the same time, but the next block takes one score per cycle.
// So the ten scores stay in the registers, and go out one by one after the last value.
module dense_two #(parameter SMALL = 0, XB = SMALL ? 4 : 8, S = SMALL ? 13 : 17) (
  input  logic                clk, rst_n,
  input  logic                in_valid,
  output logic                in_ready,
  input  logic       [XB-1:0] x,
  output logic                out_valid,
  output logic signed [S-1:0] score
);
  logic        [39:0] w;
  logic        [79:0] bias;
  logic        [7:0]  n;                 // number of the value, 0 to 143
  logic        [2:0]  d;                 // number of the pair of digits, 0 to 4
  logic        [3:0]  left;              // scores that still have to go out
  logic signed [S-1:0] y [0:9], next [0:1];
  logic signed [3:0]  wr [0:1];
  logic signed [7:0]  br [0:1];
  logic        [XB-1:0] xr;
  logic               valid, first, last, take;

  generate
    if (SMALL) begin : g_small
      weight_rom_small rom (.n, .w, .bias);
    end else begin : g_full
      weight_rom rom (.n, .w, .bias);
    end
  endgenerate
  assign in_ready = (d == 4);
  assign take     = in_valid && !(valid && last) && (left == 0);   // nothing new while the scores go out

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n     <= 0;
      d     <= 0;
      valid <= 0;
      left  <= 0;
    end else begin
      valid <= take;
      if (take) begin
        d <= (d == 4) ? 0 : d + 1;
        if (d == 4) n <= (n == 143) ? 0 : n + 1;
      end
      if (valid && last)  left <= 10;
      else if (left != 0) left <= left - 1;
    end

  always_ff @(posedge clk) begin
    if (take) begin                                                // stage 1: fetch two weights
      for (int i = 0; i < 2; i++) begin
        wr[i] <= w[4*(2*d + i) +: 4];
        br[i] <= bias[8*(2*d + i) +: 8];
      end
      xr    <= x;
      first <= (n == 0);
      last  <= (n == 143) && (d == 4);
    end
    if (valid) begin                                               // stage 2: the sums move by two places
      for (int i = 0; i < 8; i++) y[i] <= y[i+2];
      y[8] <= next[0];
      y[9] <= next[1];
    end else if (left != 0)                                        // or by one, on their way out
      for (int i = 0; i < 9; i++) y[i] <= y[i+1];
  end
  always_comb
    for (int i = 0; i < 2; i++) next[i] = (first ? br[i] : y[i]) + wr[i] * $signed({1'b0, xr});
  assign out_valid = (left != 0);
  assign score     = y[0];
endmodule
