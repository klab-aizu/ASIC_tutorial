# Session 14: memories

After this session you know what a memory costs, why its answer comes one cycle late, and how to design around that.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/14_memories/`. Open them in an editor next to this text.

Accelerators spend most of their area and power on storing and moving numbers. An image, the weights of a neural network, the last few lines of a picture: all of this has to be somewhere. You have two kinds of storage to choose from.

## Registers with an address

You already used the first kind in the FIFO: an array of flip-flops. `labs/14_memories/regfile.sv` has one port for writing and two for reading, as the register file of a processor does:

```systemverilog
logic [W-1:0] mem [0:N-1];

always_ff @(posedge clk)
  if (we) mem[waddr] <= wdata;

assign rdata1 = mem[raddr1];
assign rdata2 = mem[raddr2];
```

`mem[raddr1]` looks harmless. It's a multiplexer with N inputs, each 16 bits wide. Guess which part of the area is storage and which part is needed for the ports. Then synthesize it with 8 to 64 words of 16 bits:

```bash
scripts/synth.sh labs/14_memories/regfile.sv N=8 N=16 N=32 N=64 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
regfile            N=8            10       5074       2.99     463    128
regfile            N=16           10      10454       3.56     933    256
regfile            N=32           10      20507       3.14    1878    512
regfile            N=64           10      40833       3.48    3745   1024
```

About 40 square microns for each bit. To see where they go, print the list of gates for 16 words:

```bash
cat work/synth/regfile_N16_10/gates.rpt
```

At the end you find `sequential` with 49% of the area. These are the flip-flops. The other half is the multiplexers, in front of the flip-flops and behind them. Each additional read port adds one more large multiplexer.

The advantage of this kind: you can have as many ports as you want, and the data is there in the same cycle.

## SRAM

For more than a few thousand bits, chips use SRAM. It isn't made of standard cells. A tool or the factory supplies it as one finished block, a macro, with its own layout. One bit needs only six transistors, and all bits share the logic around them.

This has a price in how you can use it. A simple SRAM has one port, so in each cycle it either writes or reads one word. And reading takes a clock edge: you give the address before the edge, and the data comes after it.

`ram.sv` behaves in the same way:

```systemverilog
always_ff @(posedge clk)
  if (en) begin
    if (we) mem[addr] <= wdata;
    else    rdata     <= mem[addr];
  end
```

![Reading an SRAM](images/ram_wave.svg)

*Fig. 1. The address 3 is there at the first dashed edge. `mem[3]` comes out after it, while the address is already 4.*

Run the small test that writes two numbers and reads them back. Each line shows the wires in one cycle:

```bash
scripts/sim.sh labs/14_memories/ram.sv
```

```
 12 ns   en 1  we 1  addr  3  wdata  33 | rdata   x   write 33 to address 3
 22 ns   en 1  we 1  addr  4  wdata  44 | rdata   x   write 44 to address 4
 32 ns   en 1  we 0  addr  3  wdata   0 | rdata   x   ask for address 3
 42 ns   en 1  we 0  addr  4  wdata   0 | rdata  33   ask for address 4, the answer from 3 is here
 52 ns   en 0  we 0  addr  0  wdata   0 | rdata  44   ask for nothing, the answer from 4 is here
 62 ns   en 0  we 0  addr  0  wdata   0 | rdata  44   rdata keeps its value
```

In the line at 42 ns, `addr` and `rdata` belong to two different questions. This is the most common source of bugs with memories.

## Flip-flops or SRAM?

If you give `ram.sv` to Genus, it builds the memory out of flip-flops, because it has nothing else. Let's see what this costs for words of 8 bits (the largest one takes a few minutes):

```bash
scripts/synth.sh labs/14_memories/ram.sv N=16 N=64 N=256 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
ram                N=16           10       4748       2.62     409    136
ram                N=64           10      18361       3.41    1616    520
ram                N=256          10      71684       4.03    6122   2056
```

That's 35 square microns per bit, and the wires come on top. The SKY130 PDK has an SRAM macro with 1024 words of 8 bits. Its outline is 455 × 446 microns, or 203000 square microns, with everything inside. That makes 25 per bit.

| memory, 8 bits wide | flip-flops | SRAM macro |
|---|---|---|
| 16 words | 4748 | 203000 |
| 256 words | 71684 | 203000 |
| 1024 words | about 287000 (4 × 256 words) | 203000 |

A macro has a fixed size, whether you fill it or not. The two meet at about 700 words here. This macro comes from an open generator and is rather large. With the memories of a commercial factory, you change to SRAM much earlier. The way to decide stays the same: get the size of the macro, and compare.

The macro also saves power. In a cycle it moves one word, while thousands of flip-flops all get a clock.

## Working with the late answer

Here is the standard task: add all the numbers in a memory. In software it's a loop. In hardware the address counter runs, and the data follows it one cycle later.

![The control bit takes the same time as the data](images/ram_delay.svg)

*Fig. 2. When the data takes one cycle longer, the control bit that belongs to it has to take one cycle longer too.*

The sum must not add in the cycle when the address goes out, but in the next one. So `sum_ram.sv` sends the bit `reading` through a flip-flop. What comes out is `valid`: it's 1 exactly when `rdata` is good.

```systemverilog
valid <= reading;                    // the delay of the memory, copied for the control bits
last  <= reading && (raddr == N - 1);
done  <= last;
...
else if (valid) sum <= sum + rdata;
```

You will use this pattern in every pipeline of part D: whatever delay the data has, give the control bits the same delay. Then you don't have to count cycles in your head. Run the test:

```bash
scripts/sim.sh labs/14_memories/sum_ram.sv
```

```
16 numbers in 18 cycles, sum = 4080
RESULT: PASS
```

18 cycles for 16 numbers: the two extra ones are the delay at the beginning and at the end. With 1000 numbers it would be 1002. The delay costs time once, and after that there is one number in every cycle. Look at `raddr`, `rdata`, `valid` and `sum` with `gui` if you want to see it.

## Exercises

### Exercise 1: plan the memory (on paper)

An accelerator needs an image with 64 × 64 pixels, 8 bits each. Use the numbers of this session: 35 square microns per bit for flip-flops, and the macro with 1024 words of 8 bits and 203000 square microns.

1. How many bits is that, and how large is the memory with flip-flops?
2. How many macros do you need, and how large are they together?
3. How many cycles does it take to read all pixels if there is one word per cycle? The filter could work on four pixels at once. How do you connect the macros so that it gets them?
4. In 3, which pixels must be in different macros if you always need four neighbours in a row?

<details>
<summary>Solution</summary>

1. 4096 × 8 = 32768 bits, about 1.15 million square microns. That's more than one square millimetre.
2. Four macros, about 813000 square microns.
3. 4096 cycles, and one more for the delay. Put the four macros side by side and give all of them the same address. Each one delivers one pixel, so it's 1024 cycles. The area doesn't change. Designers call this banking.
4. Pixels 0, 1, 2 and 3 must be in macros 0, 1, 2 and 3, pixel 4 in macro 0 again, and so on. The lowest two bits of the pixel number select the macro, and the rest is the address. If you put pixels 0 to 1023 into the first macro, all four neighbours are in the same one, and you're back at one pixel per cycle.

</details>

### Exercise 2: a register file for a processor

**What to build.** Eight registers with 16 bits, one write port and two read ports. The starter file is a plain register file. Two things are missing that real processors need:

- Register 0 always reads as 0, and writing to it has no effect. Programs use it all the time.
- When a register is written and read in the same cycle, the read port gives the new value, `wdata`, and not the old one.

For example, if register 5 contains 100 and nothing else happens:

| `we` | `waddr` | `wdata` | `raddr1` | `rdata1` in the same cycle |
|---|---|---|---|---|
| 0 | 5 | 777 | 5 | 100 |
| 1 | 5 | 777 | 5 | 777 |
| 1 | 0 | 777 | 0 | 0 |

**Rules.** Both read ports behave in the same way. Reading takes no clock edge.

**File:** `labs/14_memories/ex/regfile_bypass.sv`

**Run:**

```bash
scripts/sim.sh labs/14_memories/ex/regfile_bypass.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

For each read port there are three cases: the address is 0, the address is the one that is being written now, or it's any other. Which one has to come first? Look at the last line of the table.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/14_memories/ex/regfile_bypass.sv
module regfile_bypass (
  input  logic        clk,
  input  logic        we,
  input  logic [2:0]  waddr,
  input  logic [15:0] wdata,
  input  logic [2:0]  raddr1, raddr2,
  output logic [15:0] rdata1, rdata2
);
  logic [15:0] mem [0:7];

  always_ff @(posedge clk)
    if (we) mem[waddr] <= wdata;

  always_comb begin
    if (raddr1 == 0)                  rdata1 = 0;          // this one first
    else if (we && waddr == raddr1)   rdata1 = wdata;      // the new value isn't in mem yet
    else                              rdata1 = mem[raddr1];

    if (raddr2 == 0)                  rdata2 = 0;
    else if (we && waddr == raddr2)   rdata2 = wdata;
    else                              rdata2 = mem[raddr2];
  end
endmodule
```

The path from `wdata` directly to the output is called a bypass or forwarding. It makes the register file a little slower, because `wdata` now goes straight through.

</details>

### Exercise 3: a long delay

**What to build.** A block that delays samples by N places, here 64. Filters and echo effects need this. The easy way is a chain of 64 registers, as in `delay_ff.sv`. Then all 512 bits move at every sample. Use a memory instead: the samples stay where they are, and only an address moves.

![A ring buffer](images/circle_buffer.svg)

*Fig. 3. The memory is a ring. The place where the new sample goes contains the oldest one.*

**Rules.**

- Use the module `ram2` from `ex/ram2.sv`. It has a read port and a write port. If both use the same address in the same cycle, the read port gives the old value.
- A sample counts only when `en` is 1. When `en` is 0, nothing changes.
- After a clock edge with `en` = 1, `out` is the sample that came 64 samples before the newest one.
- In the first 64 samples, `out` may be anything.

**Before you write**, play it through on paper with N = 4 and the samples 10, 20, 30, 40, 50, 60. Write down the contents of the four places after each sample. Which place do you read when 50 arrives?

**File:** `labs/14_memories/ex/delay_ram.sv`

**Run:**

```bash
scripts/sim.sh labs/14_memories/ex/delay_ram.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

One counter is enough. It is the address for reading and for writing. If your output is one sample too early or too late, think about what is in `rdata` after the edge: the value that was in the memory before the edge.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/14_memories/ex/delay_ram.sv
// needs: ram2.sv
module delay_ram #(parameter W = 8, N = 64) (
  input  logic         clk, rst_n,
  input  logic         en,
  input  logic [W-1:0] in,
  output logic [W-1:0] out
);
  logic [$clog2(N)-1:0] place;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)  place <= 0;
    else if (en) place <= (place == N - 1) ? 0 : place + 1;

  // Read the old sample from the place where the new one goes
  ram2 #(W, N) mem (.clk, .we(en), .waddr(place), .wdata(in), .re(en), .raddr(place), .rdata(out));
endmodule
```

Is it worth it? Synthesize both versions with `scripts/synth.sh labs/14_memories/delay_ff.sv labs/14_memories/ex/delay_ram.sv 10`:

```
design             param    limit ns   area um2   delay ns   cells    FFs
delay_ff           -              10      14804       2.17    1040    512
delay_ram          -              10      18444       3.84    1601    526
```

With flip-flops as the memory, the clever version is larger, because it needs the multiplexers and the chain doesn't. So for 64 samples, the chain is the smaller one. The memory version moves only 8 bits per sample and not 512, which saves power, and for a delay of 1000 samples it fits into an SRAM macro. The chain would then need 16 times its area, about 237000 square microns, against 203000 for the macro.

</details>

Next: [session 15, arbiters](05_arbiters.md)
