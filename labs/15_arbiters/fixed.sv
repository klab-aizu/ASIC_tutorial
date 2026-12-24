// The lowest number wins. At most one bit of grant is 1.
module fixed #(parameter N = 4) (
  input  logic [N-1:0] req,
  output logic [N-1:0] grant
);
  assign grant = req & (~req + 1);        // keeps only the lowest 1
endmodule
