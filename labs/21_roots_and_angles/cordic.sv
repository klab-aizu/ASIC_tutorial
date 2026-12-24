// Cosine and sine of an angle, with shifts and additions only.
// angle: 32768 would be 180 degrees, allowed are -16384 to 16384 (-90 to 90 degrees)
// cosine, sine: 16384 is 1.0
module cordic (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [15:0] angle,
  output logic               out_valid,
  output logic signed [15:0] cosine, sine
);
  logic signed [18:0] x, y, xs, ys;       // 3 more bits after the point than the outputs
  logic signed [18:0] z, step;            // the angle that is still missing, also with 3 more bits
  logic        [3:0]  i;
  logic               run, last;

  assign last     = run && (i == 14);
  assign in_ready = !run;

  always_comb                             // atan(1), atan(1/2), atan(1/4) ... : 262144 is 180 degrees
    case (i)
      0:  step = 65536;   1:  step = 38688;   2:  step = 20442;   3:  step = 10377;
      4:  step = 5208;    5:  step = 2607;    6:  step = 1304;    7:  step = 652;
      8:  step = 326;     9:  step = 163;     10: step = 81;      11: step = 41;
      12: step = 20;      13: step = 10;      default: step = 5;
    endcase
  assign xs = x >>> i;
  assign ys = y >>> i;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      run       <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= last;
      if (in_valid && in_ready) run <= 1;
      else if (last)            run <= 0;
    end

  always_ff @(posedge clk)
    if (in_valid && in_ready) begin
      x <= 79594;                         // 0.60725 * 16384 * 8: repairs the growth in advance
      y <= 0;
      z <= angle <<< 3;
      i <= 0;
    end else if (run) begin
      if (z >= 0) begin x <= x - ys;  y <= y + xs;  z <= z - step; end   // turn left
      else        begin x <= x + ys;  y <= y - xs;  z <= z + step; end   // turn right
      i <= i + 1;
    end

  assign cosine = (x + 4) >>> 3;
  assign sine   = (y + 4) >>> 3;
endmodule
