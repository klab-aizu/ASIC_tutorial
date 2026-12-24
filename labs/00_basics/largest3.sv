// needs: larger.sv
// Gives the largest of three numbers, with two copies of larger.
module largest3 (
  input  logic [7:0] a, b, c,
  output logic [7:0] y
);
  logic [7:0] m;                             // a wire inside the box

  larger first  (.a(a), .b(b), .y(m));
  larger second (.a(m), .b(c), .y(y));
endmodule
