// needs: deaf.sv skid.sv
// Each link has a sender, a register, and a receiver. The sender sends 1, 2, 3, ...
// The receiver counts how many items arrive and how many of them are not the next number.
module link #(parameter KIND = 0) (input logic clk, rst_n, full_speed);
  logic        in_valid = 0, in_ready, out_valid, out_ready = 0;
  logic [15:0] in_data = 1, out_data, next = 1;
  int          arrived = 0, wrong = 0;
  logic        moved = 0;

  if (KIND == 0)      stage #(16) r (.*);
  else if (KIND == 1) skid  #(16) r (.*);
  else                deaf  #(16) r (.*);

  // What happens at the rising edge
  always @(posedge clk) if (rst_n) begin
    if (out_valid && out_ready) begin
      arrived = arrived + 1;
      if (out_data !== next) wrong = wrong + 1;
      next = out_data + 1;
    end
    moved = in_valid && in_ready;
  end

  // New decisions at the falling edge. A sender that has started must wait until its item is taken.
  always @(negedge clk) if (rst_n) begin
    if (moved) in_data = in_data + 1;
    if (moved || !in_valid) in_valid = full_speed ? 1 : $urandom;
    moved = 0;
    out_ready = full_speed ? 1 : $urandom;
  end
endmodule

module tb_stage;
  logic clk = 0, rst_n = 0, full_speed = 1;
  always #5 clk = ~clk;
  link #(0) a (.*);
  link #(1) b (.*);
  link #(2) c (.*);

  initial begin
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    repeat (1002) @(posedge clk);
    #1 $display("nobody waits, 1000 cycles:   stage %0d items, skid %0d, deaf %0d", a.arrived, b.arrived, c.arrived);
    full_speed = 0;
    repeat (4000) @(posedge clk);
    #1 $display("random pauses, 4000 cycles:  stage %0d items, skid %0d, deaf %0d", a.arrived, b.arrived, c.arrived);
    $display("not the next number:         stage %0d, skid %0d, deaf %0d", a.wrong, b.wrong, c.wrong);
    if (a.wrong == 0 && b.wrong == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
