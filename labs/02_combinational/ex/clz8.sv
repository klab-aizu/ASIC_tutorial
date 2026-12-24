// Exercise 3: count leading zeros. n is the number of 0 bits above the highest 1.
// 1000_0000 gives 0, 0001_0110 gives 3, 0000_0001 gives 7, 0000_0000 gives 8.
module clz8 (
  input  logic [7:0] x,
  output logic [3:0] n
);
  assign n = 0;   // TODO
endmodule
