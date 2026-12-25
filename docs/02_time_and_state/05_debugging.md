# Session 10: debugging

After this session you have a method for finding a bug, and you've used it on five of them.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/10_debugging/`. Open them in an editor next to this text.

You will spend more time looking for bugs than writing code. That's normal. The difference between a beginner and an experienced engineer is mostly that the beginner changes something and hopes, while the engineer asks one question after another until there is only one answer left.

## The design

`packet` receives bytes and checks them. The first byte says how many data bytes follow, and the last one is a checksum:

![Length, data, checksum](images/packet_format.svg)

*Fig. 1. A packet. The checksum is the sum of the data bytes, cut to eight bits.*

It has three states, `LENGTH`, `DATA` and `CHECK`, a counter `left` for the bytes that are still missing, and a `sum`. After the last byte, `done` is 1 for one cycle, and `ok` says whether the checksum was right.

In `labs/10_debugging/` there are five versions, `packet_bug1.sv` to `packet_bug5.sv`. Each has one bug. They share the testbench `tb_packet.sv`. We do the first one together.

## 1. Read the message

Run the test of the first version:

```bash
scripts/sim.sh labs/10_debugging/packet_bug1.sv
```

```
packet 2, from 91 to 151 ns, 2 data bytes, pauses up to 0: done came 1 times, ok = 0, expected 1
packet 4, from 231 to 281 ns, 1 data bytes, pauses up to 0: done came 1 times, ok = 0, expected 1
packet 5, from 281 to 401 ns, 5 data bytes, pauses up to 2: done came 1 times, ok = 0, expected 1
208 packets, 108 wrong
RESULT: FAIL
```

Take a moment before you open any window. What works? Packet 1 is fine, and so is packet 3. `done` comes at the right time, so the counting is right, and the problem is the sum. Packet 3 was sent with a wrong checksum, so `ok = 0` was expected there, and it may have passed by accident.

So the first packet works and later ones don't. You may already have an idea. Keep it, and check it.

## 2. Go to the first error

Always the first one. Later errors may be consequences. Here it's packet 2, between 91 and 151 ns. Run the same command with `gui`:

```bash
scripts/sim.sh labs/10_debugging/packet_bug1.sv gui
```

The right signals are already in the window, because the lab folder has a list of them. Do this:

1. Click on the tab `Wave`.
2. Type `wave zoom range 0ns 160ns` into the `Transcript` and press Enter.
3. Click on `sum`, and press Tab a few times. The cursor jumps from one change to the next, and the column `Msgs` shows the values.

(With the free tools, this opens GTKWave. Drag the signals from the list into the window.)

![Two packets in ModelSim](images/sum_not_cleared.png)

*Fig. 2. Packets 1 and 2.*

## 3. Walk backwards

At 125 ns `ok` becomes 0, and it should be 1. Which signals decide that? The code says `ok <= (sum == in)`. In this cycle `in` is 252 and `sum` is 148.

Is `in` right? The two data bytes are 187 and 65, and 187 + 65 = 252. So the input is fine, and `sum` is wrong.

When did `sum` become wrong? Go to the left. It was 83 after the first byte, but the first byte was 187. So it was wrong even before that: it started at 152, and 152 + 187 - 256 = 83. And 152 is the sum of packet 1.

![From the symptom back to the cause](images/trace_back.svg)

*Fig. 3. Go from the wrong output to the signal that made it wrong, and then back in time to the moment when that signal was still right.*

Now you know what's missing: nobody clears `sum` at the start of a new packet. The reset does it once, so packet 1 is right.

The whole method is these two questions, again and again:

1. This signal is wrong. Which of the signals that it's made from is wrong?
2. Since when?

You stop when you find a place where all inputs are right and the output is wrong. The bug is there, in that line. You never have to guess.

## 4. Fix it and understand it

```systemverilog
LENGTH: begin
  left  <= in;
  sum   <= 0;                              // this line was missing
  state <= (in == 0) ? CHECK : DATA;
end
```

Open `labs/10_debugging/packet_bug1.sv`, find the state `LENGTH`, add the line and save. Then run the test again:

```bash
scripts/sim.sh labs/10_debugging/packet_bug1.sv
```

It has to end with `RESULT: PASS`. You aren't finished yet, though. Ask two more questions. Does this bug exist anywhere else? Every accumulator in your design has to be cleared at some point. And why didn't somebody notice earlier? Here, a test with only one packet would have passed.

If you change something and the error disappears, but you can't say why, the bug is still there. It has only moved.

## Red lines

In bug 5 something looks different:

```
packet 1, from 20 to 91 ns, 3 data bytes, pauses up to 0: done came 1 times, ok = x, expected 1
```

`x` means that the simulator doesn't know the value. ModelSim draws it in red. The usual reason is a register that was never written. Once there's an `x`, it spreads: `x + 187` is `x`, and `x == 252` is `x`.

![sum and ok are unknown](images/unknown_sum.png)

*Fig. 4. Bug 5. `sum` has no value for the whole first packet, and `ok` inherits that.*

The method is the same. Follow the red back to the first signal that is unknown while its inputs are known. The other sources of `x` are inputs that the testbench forgot to connect, and two drivers on the same wire.

An `x` is good news. The chip would have some random value there, and it would work on nine days out of ten. The simulator shows you the problem on the first day. Don't hide it by giving the register an initial value in the testbench.

## Habits that save time

- Make the failing test as short as possible. Two packets are easier to read than 208.
- Put the state and the counters into the wave window first. They tell you where the machine thinks it is.
- Save the list of signals. `wave_packet.do` in the lab folder is such a list, and `sim.sh` loads it by itself.
- Compare with a case that works. If length 5 passes and length 20 fails, look at both and find the first difference.
- Write down what you have ruled out. After an hour you won't remember.
- Explain the problem to somebody. You'll often find the answer in the middle of your own sentence.

## Exercises

There are four more versions of `packet`, each with one bug. For each one, do this:

1. Run the command and read the message. Which packets work, and which don't?
2. Open the waves by adding `gui` to the command. Click on the tab `Wave` and zoom in on the time of the first wrong packet.
3. Walk backwards with the two questions, until you find the line with the bug.
4. Write down three things: the first wrong signal, the time, and the reason.
5. Repair the file and run the command again.

**Done when** all four say `RESULT: PASS`, and you can explain each repair in one sentence.

### Exercise 1: an unknown value

You have already seen the picture of this one in Fig. 4. Where should `sum` get its first value?

**File:** `labs/10_debugging/packet_bug5.sv`

```bash
scripts/sim.sh labs/10_debugging/packet_bug5.sv
```

<details>
<summary>Solution</summary>

`sum` isn't in the reset, and it's cleared at the end of a packet and not at the beginning. Every packet after the first one finds a clean sum, but nobody cleaned up for the first. Clear it in `LENGTH` with `sum <= 0;`, and reset it too.

</details>

### Exercise 2: packet 7

The first six packets are fine, and from packet 7 on, about half of them are wrong. What is special about packet 7? The message tells you.

**File:** `labs/10_debugging/packet_bug2.sv`

```bash
scripts/sim.sh labs/10_debugging/packet_bug2.sv
```

<details>
<summary>Hint</summary>

It has 0 data bytes. To which state should the machine go after the length byte, and to which one does it go? Then watch `left`.

</details>

<details>
<summary>Solution</summary>

Packet 7 has no data at all. The machine goes to `DATA` anyway, and takes the checksum for the first data byte. `left` goes from 0 to 255, and the machine waits for 255 more bytes, so the following packets are swallowed. After the length byte it has to ask:

```systemverilog
state <= (in == 0) ? CHECK : DATA;
```

Zero is a legal length, and it's the case that people forget.

</details>

### Exercise 3: short packets work

Packets 1 to 5 have at most 5 data bytes, and they work. Packet 6 is the first long one, and it fails. (The packets after it suffer because the machine is out of step.) Find out what is different for a long packet, and work out from the code up to which length it works.

**File:** `labs/10_debugging/packet_bug3.sv`

```bash
scripts/sim.sh labs/10_debugging/packet_bug3.sv
```

<details>
<summary>Hint</summary>

Packet 6 has 20 data bytes. Look at the value of `left` right after the length byte.

</details>

<details>
<summary>Solution</summary>

Packets with up to 15 bytes work, longer ones don't. `left` is declared as `logic [3:0]`, so a length of 20 becomes 4. Make it `logic [7:0]`.

The tools don't stop you from storing eight bits in four. Synthesis and lint tools print a warning about it, and it's among the few warnings you should always read.

</details>

### Exercise 4: pauses

Packets 1 to 4 have no pauses between the bytes, and they work.

**File:** `labs/10_debugging/packet_bug4.sv`

```bash
scripts/sim.sh labs/10_debugging/packet_bug4.sv
```

<details>
<summary>Hint</summary>

During a pause `in_valid` is 0, and the testbench puts 238 on `in`, a number that has no meaning. Look at the moment when `ok` is decided in packet 5. What is `in` at that time?

</details>

<details>
<summary>Solution</summary>

In the state `CHECK` the machine doesn't wait for `in_valid` and compares `sum` with whatever is on the wires. Without pauses the checksum is always there, so it works. The condition has to be `if (in_valid)` and nothing else.

</details>

### All repaired?

Compare your files with the correct version:

<details>
<summary>The correct design</summary>

```systemverilog
// labs/10_debugging/packet.sv
// Receives packets of bytes and checks them. The first byte is the number of data bytes, 0 to 255.
// Then the data bytes come, and then a checksum: the sum of all data bytes, without the carries.
// A byte counts when in_valid is 1. There can be pauses anywhere.
// done is 1 for one cycle after the checksum. In this cycle, ok says whether it was right.
module packet (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] in,
  output logic       done, ok
);
  typedef enum logic [1:0] {LENGTH, DATA, CHECK} state_t;
  state_t     state;
  logic [7:0] left;          // data bytes still to come
  logic [7:0] sum;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      state <= LENGTH;
      left  <= 0;
      sum   <= 0;
      done  <= 0;
      ok    <= 0;
    end else begin
      done <= 0;
      if (in_valid)
        case (state)
          LENGTH: begin
            left  <= in;
            sum   <= 0;
            state <= (in == 0) ? CHECK : DATA;
          end
          DATA: begin
            sum  <= sum + in;
            left <= left - 1;
            if (left == 1) state <= CHECK;
          end
          default: begin
            done  <= 1;
            ok    <= (sum == in);
            state <= LENGTH;
          end
        endcase
    end
endmodule
```

</details>

## Design review: part B

1. A colleague wants to save power and makes a second clock with a counter, for the slow half of the design. What do you say? (7)
2. The logic between two registers takes 3 ns. Can the clock have 3 ns? (6)
3. A state machine hangs once a week in the lab, and never in simulation. Name two things you'd look at. (8, 9)
4. A testbench has run a million random tests without an error. What do you ask? (9)
5. The simulation shows `x` on an output for the first three cycles. Is it a problem? (10)

<details>
<summary>What we would answer</summary>

1. Use the same clock and an enable. A clock that comes from a flip-flop arrives at a different time than the main clock, and all signals between the two halves are at risk. If it's about power, the synthesis tool can switch off the clock of registers with an enable, and it does this safely.
2. No. The flip-flops need about 0.8 ns more, and you want some reserve for the wires.
3. An input that isn't in step with the clock, such as a button or another chip, and that goes straight into the state logic. And a state that nobody has thought of, without a `default`. Neither shows up in a simulation where all inputs change neatly at the falling edge.
4. What it checks, whether it goes to the edges on purpose, and which bugs it would have found. Try some mutants.
5. It depends on who looks at it. If a valid signal is 0 in these cycles, it's fine. If it's a control signal, such as `done`, it needs a reset.

</details>

Next: [session 11, datapath and controller](../03_building_blocks/01_datapath_control.md), the first one of part C
