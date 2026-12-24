// Way 4: one multiplier that works eight times for each sample
// y[n] = c0*(x[n] + x[n-7]) + c1*(x[n-1] + x[n-6]) + c2*(x[n-2] + x[n-5]) + c3*(x[n-3] + x[n-4])
// power: tb_fir/fir_serial
module fir_serial (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  input  logic signed [7:0]  c0, c1, c2, c3,      // they don't change while the filter works
  output logic               out_valid,
  output logic signed [18:0] y
);
  logic signed [7:0]  d [0:7];
  logic signed [7:0]  c;
  logic        [2:0]  k;                          // which of the eight products
  logic               run, last;
  logic signed [15:0] p;
  logic signed [18:0] sum;
  assign last     = run && (k == 7);
  assign in_ready = !run || last;                 // a new sample can come during the last step

  always_comb
    case (k)
      0, 7:    c = c0;
      1, 6:    c = c1;
      2, 5:    c = c2;
      default: c = c3;
    endcase

  assign p = d[k] * c;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      run       <= 0;
      k         <= 0;
      out_valid <= 0;
      for (int i = 0; i < 8; i++) d[i] <= 0;
    end else begin
      out_valid <= last;
      if (run) k <= k + 1;                        // 7 + 1 is 0 again
      if (in_ready) run <= in_valid;
      if (in_valid && in_ready) begin
        d[0] <= x;
        for (int i = 1; i < 8; i++) d[i] <= d[i-1];
      end
    end

  always_ff @(posedge clk)
    if (run) sum <= (k == 0) ? p : sum + p;
  assign y = sum;
endmodule
