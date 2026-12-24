// Eight broken versions of updown. grade_tb.sh compiles this file once with each value of BUG.
// Don't read it before your testbench is ready. It tells you what to test.
module updown (
  input  logic       clk, rst_n,
  input  logic       enter, leave,
  input  logic       set,
  input  logic [7:0] value,
  output logic [7:0] free,
  output logic       full
);
  localparam B = `BUG;
  assign full = (B == 1) ? (free <= 1) : (free == 0);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)                                          free <= (B == 2) ? 199 : 200;
    else if (set && !(B == 3 && (enter || leave)))       free <= (value > 200 && B != 4) ? 200 : value;
    else if (enter && (!leave || B == 5) && (free != 0 || B == 6)) free <= free - 1;
    else if (leave && !enter && (free < 200 || B == 7))  free <= (B == 8 && free == 127) ? 0 : free + 1;
endmodule
