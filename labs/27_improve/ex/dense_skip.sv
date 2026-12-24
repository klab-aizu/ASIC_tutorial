// Exercise 2: a value of 0 changes no sum. Take it in a single cycle.
// This is the dense layer from session 26. It works, but it always needs 1440 cycles.
// needs: ../../25_architecture/weight_rom.sv
// budget: 14000 um2, 10 ns, limit 10 ns
module dense_skip (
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
        if (d == 9) n <= (n == 143) ? 0 : n + 1;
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
  assign next  = (first ? br : y[0]) + wr * $signed({1'b0, xr});
  assign score = y[9];
endmodule
