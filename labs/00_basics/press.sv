// A machine that runs only while both buttons are pressed.
module press (
  input  logic left,
  input  logic right,
  output logic run
);
  assign run = left & right;
endmodule
