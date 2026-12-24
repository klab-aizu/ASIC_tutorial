// The same machine as traffic.sv with one flip-flop for each state
// The main street stays green until a car waits in the side street, but at least MAIN_MIN cycles.
module traffic_onehot #(parameter MAIN_MIN = 10, SIDE = 6, YELLOW = 3) (
  input  logic       clk, rst_n,
  input  logic       car,                 // 1: a car waits in the side street
  output logic [2:0] main_light,          // red, yellow, green
  output logic [2:0] side_light
);
  localparam logic [2:0] RED = 3'b100, YEL = 3'b010, GRN = 3'b001;

  typedef enum logic [3:0] {MAIN_GO = 4'b0001, MAIN_STOP = 4'b0010, SIDE_GO = 4'b0100, SIDE_STOP = 4'b1000} state_t;
  state_t state, next;
  logic [3:0] timer;

  // 1. Where do we go from here?
  always_comb begin
    next = state;                         // stay, unless something below says otherwise
    case (state)
      MAIN_GO:   if (timer >= MAIN_MIN - 1 && car) next = MAIN_STOP;
      MAIN_STOP: if (timer == YELLOW - 1)          next = SIDE_GO;
      SIDE_GO:   if (timer == SIDE - 1)            next = SIDE_STOP;
      SIDE_STOP: if (timer == YELLOW - 1)          next = MAIN_GO;
    endcase
  end

  // 2. Go there at the clock edge. The timer counts the cycles in the current state.
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      state <= MAIN_GO;
      timer <= 0;
    end else begin
      state <= next;
      if (next != state)    timer <= 0;
      else if (timer != 15) timer <= timer + 1;      // stop at 15 and don't wrap
    end

  // 3. What does each state show?
  always_comb begin
    main_light = RED;
    side_light = RED;
    case (state)
      MAIN_GO:   main_light = GRN;
      MAIN_STOP: main_light = YEL;
      SIDE_GO:   side_light = GRN;
      SIDE_STOP: side_light = YEL;
    endcase
  end
endmodule
