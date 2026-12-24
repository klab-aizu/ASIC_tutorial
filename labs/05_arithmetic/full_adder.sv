// Adds three bits. The result, 0 to 3, needs two bits: carry and sum.
module full_adder (
  input  logic a, b, cin,
  output logic s, cout
);
  assign s    = a ^ b ^ cin;
  assign cout = (a & b) | (a & cin) | (b & cin);
endmodule
