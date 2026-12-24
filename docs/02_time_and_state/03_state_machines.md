# Session 8: state machines

After this session you can turn a description in words into a state diagram, and the diagram into code.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/08_state_machines/`. Open them in an editor next to this text.

A C program knows what to do next because it has a current line. Hardware has no current line. If a circuit has to do things in some order, it has to remember where it is, and we call that its state. A finite state machine is a register for the state and logic that decides where to go next.

## Start with a drawing

Here's a job: a small side street meets a main street. The main street has green until a car waits in the side street, but for at least 10 cycles. Then yellow for 3 cycles, green for the side street for 6 cycles, yellow for 3, and back.

Don't write code yet. Draw a bubble for every situation that you have to tell apart, and an arrow for every way from one to another:

![State diagram of the traffic lights](images/traffic_states.svg)

*Fig. 1. Four states. The text on an arrow is the condition for taking it. As long as the condition isn't true, the machine stays.*

Check the drawing before you go on. Each state needs a way in and a way out. For each state, ask what happens with every input. What if the car drives away while the light is yellow? The diagram says: nothing special, the side street gets its green anyway. If you don't like that, now is the cheapest moment to change it.

## Three pieces of code

![Next-state logic, register, output logic](images/machine_structure.svg)

*Fig. 2. Every state machine looks like this. Only the register in the middle has a clock.*

`labs/08_state_machines/traffic.sv` has one block for each box. First give the states names:

```systemverilog
typedef enum logic [1:0] {MAIN_GO, MAIN_STOP, SIDE_GO, SIDE_STOP} state_t;
state_t state, next;
```

This makes a type with four values. Inside they are 0 to 3, but you write the names, and the simulator shows the names too.

Then the arrows:

```systemverilog
always_comb begin
  next = state;                         // stay, unless something below says otherwise
  case (state)
    MAIN_GO:   if (timer >= MAIN_MIN - 1 && car) next = MAIN_STOP;
    MAIN_STOP: if (timer == YELLOW - 1)          next = SIDE_GO;
    SIDE_GO:   if (timer == SIDE - 1)            next = SIDE_STOP;
    SIDE_STOP: if (timer == YELLOW - 1)          next = MAIN_GO;
  endcase
end
```

Put it next to Fig. 1. There is one line for each arrow. The line `next = state` at the top makes the machine stay when no condition is true, and it also prevents latches.

Then the register, with a timer that counts the cycles in the current state:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n) begin
    state <= MAIN_GO;
    timer <= 0;
  end else begin
    state <= next;
    if (next != state)    timer <= 0;
    else if (timer != 15) timer <= timer + 1;      // stop at 15 and don't wrap
  end
```

And the outputs, which depend on the state only:

```systemverilog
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
```

Why the timer stops at 15: nobody may come for an hour. A timer that wraps would be below 10 again and again, and a car would sometimes have to wait for no reason. Things that can go on forever need this kind of attention.

Run it. The testbench prints a line whenever a light changes:

```bash
scripts/sim.sh labs/08_state_machines/traffic.sv
```

```
cycle   0   main green    side red      car 0
cycle  25   main yellow   side red      car 1
cycle  28   main red      side green    car 1
cycle  34   main red      side yellow   car 1
cycle  37   main green    side red      car 1
cycle  47   main yellow   side red      car 1
...
RESULT: PASS
```

Open the waves too. Run the command with `gui`, click on the tab `Wave`, and zoom in until you see something like Fig. 3:

```bash
scripts/sim.sh labs/08_state_machines/traffic.sv gui
```

![The state machine in ModelSim](images/traffic_wave.png)

*Fig. 3. ModelSim shows the names of the states. The lights are 1 for green, 2 for yellow and 4 for red.*

The testbench doesn't compare every cycle with a model. It checks two rules that must hold whatever happens: one of the streets always has red, and no car waits longer than 20 cycles. For control logic, such rules are often the better test. The first one is why anybody would buy this circuit.

## Outputs that react at once

Our outputs depend on the state only, so they change right after a clock edge and are stable for the whole cycle. This is called a Moore machine. You can also let an output depend on an input directly:

```systemverilog
assign accept = (state == IDLE) && request;     // Mealy
```

It answers in the same cycle, one cycle earlier than a state could. The price is a path from the input pin through your logic to the output pin. If the next block does the same, and the one after it, you get a long path through the whole chip that no single designer sees. Use states by default, and direct outputs where the cycle matters.

## How to number the states

Four states fit into two flip-flops. You can also take four flip-flops, one for each state, with exactly one of them at 1. That's called one-hot. `traffic_onehot.sv` is the same machine with another `enum` line. Synthesize both, with a long and a very short time limit:

```bash
scripts/synth.sh labs/08_state_machines/traffic.sv labs/08_state_machines/traffic_onehot.sv 10 1
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
traffic            -              10        307       2.39      31      6
traffic            -               1        526       1.90      81      6
traffic_onehot     -              10        444       3.34      47      8
traffic_onehot     -               1        767       2.11     128      8
```

Many books say that one-hot is faster, because you only have to look at one bit to know the state. Not here. Our code compares all four bits (`state == MAIN_GO` means `4'b0001`), and most of the delay is in the timer anyway. One-hot can win with many states, and on FPGAs, where flip-flops are free. In an ASIC, start with the plain numbers and change it only when the state register is on your critical path.

Two flip-flops can't have a wrong value here, since all four are used. With one-hot, 12 of the 16 patterns are not a state, and with five states in three bits there are three unused ones. Add a `default` that goes back to a safe state. It costs little, and after a disturbance the machine finds its way home.

## Machine or counter

Not everything is a state machine. If you find yourself with states called `BIT0`, `BIT1`, up to `BIT7`, you want a counter. Use states for different kinds of behaviour, and counters for "the same thing N times". The traffic light has four states and one timer. Without the timer it would need a state for each cycle.

## Exercises

### Exercise 1: a drinks machine (on paper)

Draw a state diagram like Fig. 1. The machine sells one drink for 30 cents.

- It takes coins of 10 and 20 cents, one at a time.
- When there are 30 cents or more in it, it gives the drink and starts again.
- If somebody has paid 40, it also gives 10 cents back.

Draw a bubble for each state and give it a name. For each state, draw one arrow for a 10 coin and one for a 20 coin. Write next to the arrow what the machine gives.

**Done when** every state has an arrow for every coin. How many states do you need, and what does each of them stand for?

<details>
<summary>Hint</summary>

What does the machine have to remember between two coins? Only how much money is in it.

</details>

<details>
<summary>Solution</summary>

Three states: 0, 10 and 20 cents.

| State | coin 10 | coin 20 |
|---|---|---|
| 0 cents | go to 10 | go to 20 |
| 10 cents | go to 20 | drink, go to 0 |
| 20 cents | drink, go to 0 | drink and 10 back, go to 0 |

If you want outputs that depend on the state only, add two more states: "give the drink" and "give the drink and 10 cents".

</details>

### Exercise 2: find a pattern

**What to build.** In every clock cycle one bit arrives at `bit_in`. When the last four bits were 1, 0, 1, 1 in this order, `found` is 1 for one cycle, right after the clock edge that took the last bit. Patterns may overlap: the last 1 of one pattern can be the first 1 of the next.

| clock edge | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| `bit_in` at the edge | 1 | 0 | 1 | 1 | 0 | 1 | 1 |
| `found` after the edge | 0 | 0 | 0 | 1 | 0 | 0 | 1 |

**Requirements:** write it as a state machine with an `enum`, with at most five states. `found` depends only on the state.

**Before you write**, draw the diagram. Name each state after the part of the pattern that you have seen: nothing, `1`, `10`, `101`, `1011`. From each state there are two arrows, for a 0 and for a 1. The arrows for the right bit are easy. For a wrong bit, ask: do the last bits I've seen make a new beginning?

**File:** `labs/08_state_machines/ex/find_1011.sv`

**Run:**

```bash
scripts/sim.sh labs/08_state_machines/ex/find_1011.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

An example for a wrong bit: you have seen `101`, and now a 0 comes. The last bits are `1010`. The end of this is `10`, and that's the beginning of the pattern. So go to the state `10` and not back to the start.

For the code, take `traffic.sv` as a model. You don't need the timer.

</details>

<details>
<summary>Solution</summary>

![State diagram for 1011](images/find_states.svg)

*Fig. 4. A wrong bit doesn't always send you back to the start.*

```systemverilog
// labs/08_state_machines/ex/find_1011.sv
module find_1011 (
  input  logic clk, rst_n,
  input  logic bit_in,
  output logic found
);
  // The name says how much of the pattern we have seen
  typedef enum logic [2:0] {NOTHING, S1, S10, S101, S1011} state_t;
  state_t state;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) state <= NOTHING;
    else
      case (state)
        NOTHING: state <= bit_in ? S1    : NOTHING;
        S1:      state <= bit_in ? S1    : S10;
        S10:     state <= bit_in ? S101  : NOTHING;
        S101:    state <= bit_in ? S1011 : S10;
        S1011:   state <= bit_in ? S1    : S10;
        default: state <= NOTHING;
      endcase

  assign found = (state == S1011);
endmodule
```

For a small machine you can put the next state directly into the `always_ff`, as here. There is another solution without any states: a shift register with the last four bits and a comparison with `4'b1011`. It's shorter. State machines get better when the pattern is long or has conditions in it.

</details>

### Exercise 3: send a byte over one wire

**What to build.** A serial port (UART) sends a byte bit by bit over a single wire, `tx`:

![A frame on the serial line](images/uart_frame.svg)

*Fig. 5. The line is 1 at rest. A start bit of 0, eight data bits with the lowest first, then a stop bit of 1.*

The rules:

1. While nothing is sent, `tx` is 1 and `busy` is 0.
2. If `start` is 1 at a clock edge and `busy` is 0, take the byte from `data`. Right after this edge, `busy` is 1 and the start bit begins (`tx` = 0).
3. Every bit lasts `CLKS` clock cycles. The test uses 8.
4. Then come `data[0]`, `data[1]`, up to `data[7]`, and the stop bit, which is 1.
5. After the stop bit, `busy` goes back to 0.
6. While `busy` is 1, `start` and `data` are ignored. They can change at any time.

This is the first design with everything in it: a state, two counters and a shift register. Take your time. Plan the registers before you write.

**File:** `labs/08_state_machines/ex/uart_tx.sv`

**Run:**

```bash
scripts/sim.sh labs/08_state_machines/ex/uart_tx.sv
```

If it fails, look at the waves. Add `gui` to the command, click on the tab `Wave`, press `f`, and zoom in on the first frame. Compare it with Fig. 5.

**Done when** the last line is `RESULT: PASS`. The test sends 50 bytes.

<details>
<summary>Hint 1: which registers</summary>

- `busy`: are we sending?
- `tx`: the output itself
- `count`: the clock cycle within the current bit, from 0 to `CLKS - 1`
- `bits`: which bit we are sending, from 0 (start bit) to 9 (stop bit)
- `frame`: what is still to be sent. Shift it to the right after each bit.

</details>

<details>
<summary>Hint 2: which cases</summary>

In an `always_ff`, after the reset:

1. Not busy: if `start` is 1, load everything and set `tx` to 0. Otherwise do nothing.
2. Busy, and `count` hasn't reached `CLKS - 1`: count one up.
3. Busy, and `count` is at the end: set it to 0. If this was bit 9, you're finished. Otherwise go to the next bit and put it on `tx`.

</details>

<details>
<summary>Solution</summary>

One bit called `busy` is enough as a state. The rest is counting. (`'1` is a short way to write "all bits are 1", whatever the width.)

```systemverilog
// labs/08_state_machines/ex/uart_tx.sv
module uart_tx #(parameter CLKS = 8) (
  input  logic       clk, rst_n,
  input  logic       start,
  input  logic [7:0] data,
  output logic       tx,
  output logic       busy
);
  logic [8:0]              frame;     // what is still to send, the next bit on the right
  logic [3:0]              bits;      // number of the current bit, 0 to 9
  logic [$clog2(CLKS)-1:0] count;     // clock cycles in the current bit

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      busy  <= 0;
      tx    <= 1;
      frame <= '1;
      bits  <= 0;
      count <= 0;
    end else if (!busy) begin
      if (start) begin
        busy  <= 1;
        tx    <= 0;                   // the start bit
        frame <= {1'b1, data};        // data and the stop bit wait
        bits  <= 0;
        count <= 0;
      end
    end else if (count != CLKS - 1) begin
      count <= count + 1;
    end else begin
      count <= 0;
      if (bits == 9) busy <= 0;
      else begin
        bits  <= bits + 1;
        tx    <= frame[0];
        frame <= {1'b1, frame[8:1]};
      end
    end
endmodule
```

A version with the states IDLE, START, DATA and STOP is just as good, and maybe easier to read. This one uses the fact that start and stop bits are sent exactly like data.

If your version failed by one cycle: count from 0 to `CLKS - 1`, and remember that `tx` is a register, so it changes one edge after you decide.

</details>

Next: [session 9, testbenches](04_testbenches.md)
