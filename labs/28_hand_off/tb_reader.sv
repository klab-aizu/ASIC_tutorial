// Works with the RTL and with the gates. The inputs change 3 ns after the clock edge, as reader.sdc says.
//   +n=20      number of pictures (at most 200)
//   +clk=8     period of the clock in ns, the standard is 10
module tb_reader;
  logic clk = 0, rst_n = 1, in_valid = 0, in_ready, out_valid;
  logic [7:0] pixel = 0;
  logic [3:0] result;
  int pix [0:39199], answer [0:199], says [0:399];
  int pics = 20, sent = 0, got = 0, good = 0, errors = 0, cyc = 0, file, r, v;
  real period = 10;
  reader dut (.*);
  function int number();  r = $fscanf(file, "%d", v);  number = v; endfunction
  always begin #(period / 2) clk = 1;  #(period - period / 2) clk = 0; end
  always @(posedge clk) begin
    cyc = cyc + 1;
    if (rst_n && out_valid === 1) begin
      if (result !== says[2*got + 1]) begin errors++; if (errors < 6) $display("picture %0d: %b, the model says %0d", got, result, says[2*got + 1]); end
      if (result === answer[got]) good = good + 1;
      got = got + 1;
    end
    if (rst_n && (in_ready === 1'bx || out_valid === 1'bx) && cyc > 12) begin errors++; if (errors < 6) $display("%0.1f ns: in_ready is %b and out_valid is %b", $realtime, in_ready, out_valid); end
    if (in_valid && in_ready === 1) sent = sent + 1;
    #(0.3 * period);
    in_valid = (cyc > 8) && (sent < 196 * pics);
    pixel = in_valid ? pix[sent] : 0;
  end
  initial begin
    if ($value$plusargs("n=%d", r)) pics = r;
    if ($value$plusargs("clk=%f", period)) ;
    file = $fopen("../../../labs/24_network/digits.txt", "r");       // the simulation runs in work/sim/... or work/hand_off/...
    for (int n = 0; n < 200; n++) begin answer[n] = number();  for (int i = 0; i < 196; i++) pix[196*n+i] = number(); end
    file = $fopen("../../../labs/27_improve/answers.txt", "r");
    for (int n = 0; n < 400; n++) says[n] = number();
  end
  initial begin
    #1 rst_n = 0;  #(3.73 * period) rst_n = 1;                                  // it ends in the middle of a cycle, on purpose
    while (got < pics && cyc < 2500 * (pics + 1) && errors < 100) @(negedge clk);
    if (got != pics) begin errors++; $display("%0d results came, there should be %0d", got, pics); end
    $display("%0d pictures, %0d read correctly, clock period %0.2f ns", got, good, period);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
