// No design here, only a place to try things. Change the lines and run it again.
module tb_bits;
  logic [7:0] a, b;
  logic [3:0] tiny;

  initial begin
    a = 8'd12;                                   // the same number, written in three ways
    $display("decimal %0d   binary %b   hexadecimal %h", a, a, a);
    a = 8'b0000_1100;
    $display("decimal %0d   binary %b   hexadecimal %h", a, a, a);
    a = 8'h0C;
    $display("decimal %0d   binary %b   hexadecimal %h", a, a, a);

    $display("a[3] = %b, a[0] = %b, a[3:0] = %b", a[3], a[0], a[3:0]);

    b = 8'd10;
    $display("a & b = %b", a & b);
    $display("a | b = %b", a | b);
    $display("a ^ b = %b", a ^ b);
    $display("  ~a  = %b", ~a);
    $display("a + b = %0d", a + b);
    $display("a > b = %b", a > b);
    $display("{a[3:0], b[3:0]} = %b", {a[3:0], b[3:0]});

    tiny = 8'd20;                               // 20 doesn't fit into 4 bits
    $display("tiny = %0d", tiny);
    $finish;
  end
endmodule
