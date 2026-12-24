// The average of two numbers, four times. Only some of them are right.
module average (
  input  logic [7:0] a, b,
  output logic [7:0] y1, y2, y3, y4
);
  logic [8:0] sum;

  assign y1  = (a + b) >> 1;
  assign y2  = (a + b) / 2;
  assign sum = a + b;
  assign y3  = sum >> 1;
  assign y4  = (9'(a) + b) >> 1;
endmodule
