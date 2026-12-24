// Sends 200 pictures and compares the result of each layer with the model.
//   +n=3        only the first three pictures
//   +pic=FILE   your own picture, 14 lines with 14 characters. Give the full path.
module tb_broken;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, went = 0;
  logic [7:0] pixel = 0;
  logic [3:0] result;
  int answer [0:199], pix [0:39199], conv [0:115199], pool [0:28799], score [0:1999], want [0:199];
  int pics = 200, sent = 0, c = 0, p = 0, s = 0, got = 0, good = 0, errors = 0, cyc = 0, t_in = 0, t_out = 0, longest = 0;
  int px_wait = 0, c_wait = 0, p_wait = 0, p_idle = 0, file, r, v;
  logic model = 1;                                   // 0: there is no model, only show the result
  string name;
  broken dut (.*);
  always #5 clk = ~clk;

  function int number();  r = $fscanf(file, "%d", v);  number = v; endfunction
  task read_drawing();                               // a space or a dot is black, everything else is white
    int x, y, ch;
    for (int i = 0; i < 196; i++) pix[i] = 0;
    file = $fopen(name, "r");  x = 0;  y = 0;
    if (file == 0) $display("cannot open %s", name);
    else for (ch = $fgetc(file); ch != -1 && y < 14; ch = $fgetc(file))
      if (ch == 10) begin x = 0; y = y + 1; end
      else if (ch != 13) begin if (x < 14 && ch != 32 && ch != 46) pix[14*y+x] = 255;  x = x + 1; end
  endtask
  task wrong(input string layer, input int n, input int size, input int is, input int should);
    errors++;
    if (errors <= 5) $display("%s: picture %0d, value %0d is %0d, the model says %0d", layer, n / size, n % size, is, should);
  endtask
  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    if (model && dut.c_valid && dut.c_ready) begin if (dut.c_data !== conv[c])  wrong("conv ", c, 576, dut.c_data, conv[c]);  c = c + 1; end
    if (model && dut.p_valid && dut.p_ready) begin if (dut.p_data !== pool[p])  wrong("pool ", p, 144, dut.p_data, pool[p]);  p = p + 1; end
    if (model && dut.s_valid)                begin if (dut.s_data !== score[s]) wrong("score", s, 10,  dut.s_data, score[s]); s = s + 1; end
    if (out_valid === 1) begin
      if (!model) $display("this is a %0d", result);
      else if (result !== want[got]) wrong("digit", got, 1, result, want[got]);
      if (result === answer[got]) good = good + 1;
      if (got > 0 && cyc - t_out > longest) longest = cyc - t_out;
      if (got == 0) t_in = cyc;
      t_out = cyc;  got = got + 1;
    end
    if (in_valid && !in_ready) px_wait = px_wait + 1;
    if (dut.p_valid && !dut.p_ready) p_wait = p_wait + 1;
    if (!dut.p_valid) p_idle = p_idle + 1;
    if (dut.c_valid && !dut.c_ready) c_wait = c_wait + 1;
    went = in_valid && in_ready;
    if (went) sent = sent + 1;
  end
  always @(negedge clk) if (rst_n) begin
    in_valid = (sent < 196 * pics);  pixel = in_valid ? pix[sent] : 0;
  end
  initial begin
    if ($value$plusargs("n=%d", r)) pics = r;
    if ($value$plusargs("pic=%s", name)) begin pics = 1; model = 0; read_drawing(); end
    else begin
      file = $fopen("vectors.txt", "r");
      for (int n = 0; n < pics; n++) begin
        answer[n] = number();
        for (int i = 0; i < 196; i++) pix[196*n+i]   = number();
        for (int i = 0; i < 576; i++) conv[576*n+i]  = number();
        for (int i = 0; i < 144; i++) pool[144*n+i]  = number();
        for (int i = 0; i < 10; i++)  score[10*n+i]  = number();
        want[n] = number();
      end
    end
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while (got < pics && cyc < 3000 * pics + 3000) @(negedge clk);
    repeat (20) @(negedge clk);
    if (got != pics) begin errors++; $display("%0d results came, there should be %0d", got, pics); end
    if (model) begin
    $display("%0d pictures, %0d of them read correctly", got, good);
    $display("first result after %0d cycles, then one every %0d cycles", t_in, longest);
    $display("cycles in which a pixel waited: %0d, a conv value: %0d, a pool value: %0d, no pool value: %0d", px_wait / pics, c_wait/pics, p_wait/pics, p_idle/pics);
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
