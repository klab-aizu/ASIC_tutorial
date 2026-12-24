// needs: counter.sv
// Minutes and seconds. FAST is the number of clock cycles in one second.
module clock_display #(parameter FAST = 50_000_000) (
  input  logic       clk, rst_n,
  output logic [5:0] minutes, seconds
);
  logic tick, minute, hour;
  logic [$clog2(FAST)-1:0] unused;

  counter #(FAST) prescale (.clk, .rst_n, .en(1'b1),  .count(unused),  .last(tick));
  counter #(60)   sec      (.clk, .rst_n, .en(tick),  .count(seconds), .last(minute));
  counter #(60)   min      (.clk, .rst_n, .en(minute), .count(minutes), .last(hour));
endmodule
