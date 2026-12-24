// The test for all versions of the digit reader: it sends pictures as fast as the design takes them, and checks the results.
//   +n=20        only the first 20 pictures (there are 200)
//   +every=2500  a new picture starts every 2500 cycles, for the measurement of the power
module send_digits #(parameter SMALL = 0, LIMIT = 2000) (
  output logic       clk, rst_n,
  output logic       in_valid,
  input  logic       in_ready,
  output logic [7:0] pixel,
  input  logic       out_valid,
  input  logic [3:0] result
);
  int pix [0:39199], answer [0:199], says [0:399];
  int pics = 200, every = 0, sent = 0, got = 0, good = 0, last = 0, longest = 0, errors = 0, cyc = 0, file, r, v;
  function int number();  r = $fscanf(file, "%d", v);  number = v; endfunction
  initial begin clk = 0; rst_n = 0; in_valid = 0; pixel = 0; end
  always #5 clk = ~clk;
  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    if (out_valid === 1) begin
      if (result !== says[2*got + SMALL]) begin errors++; if (errors < 6) $display("picture %0d: %0d, the model says %0d", got, result, says[2*got + SMALL]); end
      if (result === answer[got]) good = good + 1;
      if (got > 0 && cyc - last > longest) longest = cyc - last;
      last = cyc;  got = got + 1;
    end
    if (in_valid && in_ready === 1) sent = sent + 1;
  end
  always @(negedge clk) if (rst_n) begin
    in_valid = (sent < 196 * pics) && (cyc >= every * (sent / 196));
    pixel = in_valid ? pix[sent] : 0;
  end
  initial begin
    if ($value$plusargs("n=%d", r)) pics = r;
    if ($value$plusargs("every=%d", r)) every = r;
    file = $fopen("../../../labs/24_network/digits.txt", "r");      // the simulation runs in work/sim/... or work/power/...
    for (int n = 0; n < 200; n++) begin answer[n] = number();  for (int i = 0; i < 196; i++) pix[196*n+i] = number(); end
    file = $fopen("../../../labs/27_improve/answers.txt", "r");
    for (int n = 0; n < 400; n++) says[n] = number();
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while (got < pics && cyc < (3000 + every) * (pics + 1)) @(negedge clk);
    repeat (20) @(negedge clk);
    if (got != pics) begin errors++; $display("%0d results came, there should be %0d", got, pics); end
    $display("%0d pictures, %0d read correctly, one result every %0d cycles", pics, good, longest);
    if (every == 0 && longest > LIMIT) begin errors++; $display("too slow: at most %0d cycles are allowed", LIMIT); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
