// A counter for free places in a car park with 200 places.
//  - The reset makes free = 200.
//  - A car goes in (enter = 1): one place less. A car goes out (leave = 1): one more.
//  - Both in the same cycle: nothing changes.
//  - free never goes below 0 or above 200.
//  - full is 1 when free is 0.
//  - set = 1 loads value and wins over enter and leave. A value above 200 loads 200.
module updown (
  input  logic       clk, rst_n,
  input  logic       enter, leave,
  input  logic       set,
  input  logic [7:0] value,
  output logic [7:0] free,
  output logic       full
);
  assign full = (free == 0);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)                            free <= 200;
    else if (set)                          free <= (value > 200) ? 200 : value;
    else if (enter && !leave && free != 0) free <= free - 1;
    else if (leave && !enter && free < 200) free <= free + 1;
endmodule
