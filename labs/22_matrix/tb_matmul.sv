// needs: matmul_1.sv matmul_4.sv pe.sv wait_n.sv matmul_sys.sv
module tb_matmul;
  logic clk = 0, rst_n = 0, start = 0;
  logic signed [7:0] a [0:15], b [0:15];
  int want [0:15];
  int errors = 0, cyc, n1, n4, t1, t4, ts;
  // one number per cycle
  logic busy1, v1;  logic [3:0] aa, ba;  logic signed [7:0] ad, bd;  logic signed [17:0] c1;
  matmul_1 one (.clk, .rst_n, .start, .busy(busy1), .a_addr(aa), .b_addr(ba), .a_data(ad), .b_data(bd), .out_valid(v1), .c(c1));
  always @(posedge clk) begin ad <= a[aa];  bd <= b[ba]; end
  // four numbers per cycle
  logic busy4, v4;  logic [1:0] ar, bc;  logic [31:0] ad4, bd4;  logic signed [17:0] c4;
  matmul_4 four (.clk, .rst_n, .start, .busy(busy4), .a_row(ar), .b_col(bc), .a_data(ad4), .b_data(bd4), .out_valid(v4), .c(c4));
  always @(posedge clk) for (int n = 0; n < 4; n++) begin ad4[8*n +: 8] <= a[4*ar + n];  bd4[8*n +: 8] <= b[4*n + bc]; end
  // also four numbers per cycle, but columns of A and rows of B
  logic busys, vs;  logic [1:0] k;  logic [31:0] ads, bds;  logic [3:0] caddr = 0;  logic signed [17:0] cs;
  matmul_sys sys (.clk, .rst_n, .start, .busy(busys), .k, .a_data(ads), .b_data(bds), .done(vs), .c_addr(caddr), .c(cs));
  always @(posedge clk) for (int n = 0; n < 4; n++) begin ads[8*n +: 8] <= a[4*n + k];  bds[8*n +: 8] <= b[4*k + n]; end

  always #5 clk = ~clk;
  task check(input string name, input int n, input int value);
    if (value !== want[n]) begin errors++; if (errors <= 5) $display("%s: C[%0d][%0d] = %0d, expected %0d", name, n / 4, n % 4, value, want[n]); end
  endtask
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int m = 0; m < 200; m++) begin
      for (int n = 0; n < 16; n++) begin
        a[n] = (m == 0) ? n + 1 : (m == 1) ? -128 : $urandom;
        b[n] = (m == 0) ? (n % 5 == 0) : (m == 1) ? -128 : $urandom;
      end
      for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) begin
        want[4*i + j] = 0;
        for (int q = 0; q < 4; q++) want[4*i + j] = want[4*i + j] + a[4*i + q] * b[4*q + j];
      end
      start = 1;  cyc = 0;  n1 = 0;  n4 = 0;  ts = 0;
      while ((n1 < 16 || n4 < 16 || ts == 0) && cyc < 100) begin
        @(negedge clk);  start = 0;  cyc++;
        if (v1 === 1) begin if (n1 < 16) check("matmul_1", n1, c1);  n1++;  t1 = cyc; end
        if (v4 === 1) begin if (n4 < 16) check("matmul_4", n4, c4);  n4++;  t4 = cyc; end
        if (vs === 1) begin ts = cyc;  for (int n = 0; n < 16; n++) begin caddr = n;  #0.1 check("matmul_sys", n, cs); end end
      end
      if (n1 != 16 || n4 != 16 || ts == 0) begin errors++; $display("%0d and %0d numbers came, done of matmul_sys after %0d", n1, n4, ts); end
      repeat (3) @(negedge clk);
    end
    $display("matmul_1:   1 multiplier,   last result after %0d cycles", t1);
    $display("matmul_4:   4 multipliers,  last result after %0d cycles", t4);
    $display("matmul_sys: 16 multipliers, last result after %0d cycles", ts);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
