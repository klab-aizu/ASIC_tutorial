module tb_packet;
  logic clk = 0, rst_n = 0, in_valid = 0, done, ok;
  logic [7:0] in = 0;
  int errors = 0, number = 0;
  packet dut (.*);
  always #5 clk = ~clk;

  int  seen = 0;                       // how often done was 1, and the ok that came with it
  logic seen_ok;
  always @(negedge clk) if (done !== 0 && rst_n) begin seen++; seen_ok = ok; end

  task send_byte(input logic [7:0] x, input int pause);
    in_valid = 0;  in = 8'hEE;
    repeat (pause) @(negedge clk);
    in_valid = 1;  in = x;
    @(negedge clk);  #1 in_valid = 0;  in = 8'hEE;
  endtask

  // Sends a packet. good = 0 makes the checksum wrong.
  task packet(input int length, input int max_pause, input logic good);
    logic [7:0] sum, x;
    realtime begun;
    sum = 0;  seen = 0;  number++;  begun = $realtime;
    send_byte(length, $urandom_range(max_pause));
    for (int i = 0; i < length; i++) begin
      x = $urandom;  sum = sum + x;
      send_byte(x, $urandom_range(max_pause));
    end
    send_byte(good ? sum : sum + 1, max_pause);
    repeat (2) @(negedge clk);  #1;
    if (seen != 1 || seen_ok !== good) begin
      errors++;
      if (errors <= 3) $display("packet %0d, from %0.0f to %0.0f ns, %0d data bytes, pauses up to %0d: done came %0d times, ok = %b, expected %b",
                                number, begun, $realtime, length, max_pause, seen, seen_ok, good);
    end
  endtask

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    packet(3, 0, 1);
    packet(2, 0, 1);
    packet(4, 0, 0);
    packet(1, 0, 1);
    packet(5, 2, 1);
    packet(20, 0, 1);
    packet(0, 0, 1);
    repeat (200) packet($urandom_range(40), $urandom_range(3), $urandom);
    packet(255, 0, 1);
    $display("%0d packets, %0d wrong", number, errors);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
