// Something is missing here. What is y when en is 0?
module forgot (
  input  logic       en,
  input  logic [7:0] a,
  output logic [7:0] y
);
  always_comb
    if (en) y = a;
endmodule
