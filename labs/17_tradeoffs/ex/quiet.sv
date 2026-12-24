// Exercise 3: a multiplier that is used only now and then. The function is right, but it wastes power.
// One clock edge after in_valid = 1, the inputs are in a register. After one more edge,
// p = a * b, and out_valid = 1 for one cycle. When out_valid = 0, p may be anything.
// power: tb_quiet/dut
// power budget: 400 uW
module quiet (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [15:0] a, b,
  output logic        out_valid,
  output logic [31:0] p
);
  logic        valid;
  logic [15:0] ar, br;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, valid} <= 0;
    else        {out_valid, valid} <= {valid, in_valid};

  always_ff @(posedge clk) begin   // TODO: what moves here although nobody needs it?
    ar <= a;
    br <= b;
    p  <= ar * br;
  end
endmodule
