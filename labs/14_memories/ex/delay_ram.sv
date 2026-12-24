// needs: ram2.sv
// Exercise 3: a delay of N samples with a memory. A sample counts when en = 1.
// After a clock edge with en = 1, out is the sample that came in N samples before the newest one.
// In the first N samples out may be anything.
module delay_ram #(parameter W = 8, N = 64) (
  input  logic         clk, rst_n,
  input  logic         en,
  input  logic [W-1:0] in,
  output logic [W-1:0] out
);
  assign out = 0;   // TODO: use the module ram2 and one counter
endmodule
