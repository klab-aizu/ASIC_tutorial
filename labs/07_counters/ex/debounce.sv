// Exercise 3: a button bounces for a while when somebody presses it.
// clean takes the new value of button after button had it at N clock edges in a row.
// If button goes back in between, start again. clean is 0 after the reset.
module debounce #(parameter N = 20) (
  input  logic clk, rst_n,
  input  logic button,
  output logic clean
);
  assign clean = button;   // TODO
endmodule
