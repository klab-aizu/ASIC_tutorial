// needs: stats_two.sv stats.sv stats_slow.sv
module tb_stats;
  logic clk = 0, rst_n = 0;
  logic [2:0] in_valid = 0, in_ready, out_valid, went = 0;
  logic [7:0] x [0:2], mean [0:2];
  logic [13:0] v [0:2];
  int data [0:3599];
  int sent [0:2], got [0:2], full [0:2], errors = 0, cyc = 0, file, r;
  stats_two two (.clk, .rst_n, .in_valid(in_valid[0]), .in_ready(in_ready[0]), .x(x[0]), .out_valid(out_valid[0]), .mean(mean[0]), .var_x(v[0]));
  stats     one (.clk, .rst_n, .in_valid(in_valid[1]), .in_ready(in_ready[1]), .x(x[1]), .out_valid(out_valid[1]), .mean(mean[1]), .var_x(v[1]));
  stats_slow slow (.clk, .rst_n, .in_valid(in_valid[2]), .in_ready(in_ready[2]), .x(x[2]), .out_valid(out_valid[2]), .mean(mean[2]), .var_x(v[2]));
  always #5 clk = ~clk;
  function int sample(input int n);  sample = data[(n / 16) * 18 + n % 16]; endfunction
  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    for (int d = 0; d < 3; d++) begin
      if (out_valid[d] === 1) begin
        if (got[d] < 200 && (mean[d] !== data[got[d]*18 + 16] || v[d] !== data[got[d]*18 + 17])) begin
          errors++;
          if (errors <= 5) $display("design %0d, block %0d: mean %0d, variance %0d, the model says %0d and %0d", d, got[d], mean[d], v[d], data[got[d]*18 + 16], data[got[d]*18 + 17]);
        end
        got[d] = got[d] + 1;  if (got[d] == 100) full[d] = cyc;
      end
      went[d] = in_valid[d] && in_ready[d] === 1;  if (went[d]) sent[d] = sent[d] + 1;
    end
  end
  always @(negedge clk) if (rst_n)
    for (int d = 0; d < 3; d++) begin
      if (went[d]) in_valid[d] = 0;
      if (!in_valid[d]) begin in_valid[d] = sent[d] < 3200 && (sent[d] < 1700 || $urandom_range(2) == 0);  x[d] = in_valid[d] ? sample(sent[d]) : $urandom; end
    end
  initial begin
    for (int d = 0; d < 3; d++) begin sent[d] = 0;  got[d] = 0;  full[d] = 0;  x[d] = 0; end
    file = $fopen("vectors.txt", "r");
    for (int i = 0; i < 3600; i++) r = $fscanf(file, "%d", data[i]);
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while ((got[0] < 200 || got[1] < 200 || got[2] < 200) && cyc < 12000) @(negedge clk);
    $display("stats_two:  100 blocks in %0d cycles", full[0]);
    $display("stats:      100 blocks in %0d cycles", full[1]);
    $display("stats_slow: 100 blocks in %0d cycles", full[2]);
    if (got[0] != 200 || got[1] != 200 || got[2] != 200) begin errors++; $display("%0d, %0d and %0d of 200 results came", got[0], got[1], got[2]); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
