# Session 15: arbiters

After this session you can share one expensive unit between several users, and nobody has to wait forever.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/15_arbiters/`. Open them in an editor next to this text.

A memory has one port, and three blocks want to read from it. A multiplier costs as much as 16 adders, so you'd like to build only one. In both cases somebody has to decide who may use it in this cycle. This somebody is an arbiter.

![Four clients and one shared unit](images/arbiter.svg)

*Fig. 1. Each client has a wire `req` to ask and gets a wire `grant` back. In each cycle at most one `grant` is 1.*

With N clients, `req` and `grant` are vectors of N bits. `req = 4'b1010` means that clients 1 and 3 ask. If client 1 wins, `grant` is `4'b0010`.

## The lowest number wins

The simplest rule is a fixed order. `labs/15_arbiters/fixed.sv` has one line:

```systemverilog
assign grant = req & (~req + 1);        // keeps only the lowest 1
```

Try it by hand with 1010. `~req` is 0101, plus 1 is 0110. And 1010 `&` 0110 is 0010. The addition stops at the lowest 1, everything above it is inverted, and the AND removes that part.

## Taking turns

A fixed order isn't fair. If client 0 asks all the time, the others get nothing. This is called starvation. The usual answer is round robin: whoever was served last goes to the end of the line.

![Fixed order and round robin](images/turns.svg)

*Fig. 2. All four clients ask in every cycle.*

How do you build "everybody after the last winner first"? With a mask. It has a 1 for every client above the last winner. First look only at the requests that pass the mask. If there are none, look at all of them.

![The mask](images/rr_mask.svg)

*Fig. 3. Clients 3, 1 and 0 ask, and the last winner was 1. Client 3 is next, although 0 and 1 have lower numbers.*

In `round_robin.sv` it looks like this:

```systemverilog
assign high       = req & mask;
assign first_high = high & (~high + 1);
assign first_any  = req & (~req + 1);
assign grant      = (high != 0) ? first_high : first_any;

always_ff @(posedge clk or negedge rst_n)
  if (!rst_n)          mask <= 0;
  else if (grant != 0) mask <= ~(grant | (grant - 1));     // the winner and all below it get 0
```

Both arbiters get the same requests in the testbench. It counts how often each client wins in 1000 cycles. Before you run it, guess the numbers for the last case, where each client asks in half of the cycles at random:

```bash
scripts/sim.sh labs/15_arbiters/round_robin.sv
```

```
all four ask all the time, 1000 cycles:
   fixed        1000    0    0    0
   round robin   250  250  250  250
only 1 and 3 ask:
   fixed           0 1000    0    0
   round robin     0  500    0  500
each one asks in half of the cycles:
   fixed         503  224  126   81
   round robin   245  219  222  248
RESULT: PASS
```

In the second case, round robin doesn't waste cycles on clients that don't ask. A simple counter that gives everybody a fixed turn would lose half of them.

## What fairness costs

Synthesize both with 4 to 32 clients:

```bash
scripts/synth.sh labs/15_arbiters/fixed.sv labs/15_arbiters/round_robin.sv N=4 N=8 N=16 N=32 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fixed              N=4            10         25       0.67       4      0
fixed              N=8            10         68       1.39      10      0
fixed              N=16           10        156       3.75      21      0
fixed              N=32           10        355       8.42      55      0
round_robin        N=4            10        180       3.33      21      3
round_robin        N=8            10        378       4.39      42      7
round_robin        N=16           10        822       8.16      92     15
round_robin        N=32           10       2213       9.79     288     31
```

Next to a multiplier, the area hardly matters. The delay does. An arbiter often sits in the middle of a long path: the request comes out of some logic, `grant` selects the data, and the data goes into the shared unit, all in one cycle. For many clients, people put a register behind the arbiter, or they build a tree of small ones.

A fixed order is sometimes what you want. If a camera loses pixels when it waits and a processor only gets a little slower, the camera goes first. Then calculate whether something is left for the others.

## Exercises

### Exercise 1: who wins? (on paper)

`req` has these values in six cycles. The left bit is client 3. The mask starts with 0000.

| cycle | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| `req` | 1100 | 1101 | 0111 | 1010 | 0000 | 0001 |

1. Who wins in each cycle with `fixed`?
2. Who wins with `round_robin`? Write down the mask for each cycle too.
3. Client 2 asks and keeps asking until it wins. How many cycles can it take at most with each arbiter?

<details>
<summary>Solution</summary>

1. 2, 0, 0, 1, nobody, 0.
2. The mask in the table is the one that is used in this cycle:

   | cycle | 1 | 2 | 3 | 4 | 5 | 6 |
   |---|---|---|---|---|---|---|
   | `mask` | 0000 | 1000 | 0000 | 1110 | 1100 | 1100 |
   | winner | 2 | 3 | 0 | 1 | nobody | 0 |

   In cycle 5 nobody wins, so the mask stays. In cycle 6, 0001 `&` 1100 is 0, and the second choice counts.
3. With round robin, the three others can each win once before it, so it wins in the fourth cycle at the latest. With the fixed order there is no limit: 0 and 1 can go on forever.

</details>

### Exercise 2: keep it until you're done

**What to build.** On a bus, a transfer often takes several cycles, and nobody may interrupt it. So the winner keeps the grant until it says that it's finished.

**Rules.**

- If nobody has the grant, give it to the next client in the circle that asks, in the same cycle. The order is the one of `round_robin.sv`.
- The winner keeps the grant until a cycle in which `last` is 1. In this cycle it still has it. `req` may go to 0 in between, and the grant stays.
- In the cycle after that, the next one can win.
- A transfer can be a single cycle long: then `last` is 1 in the first cycle.

An example. Clients 0 and 2 ask, and after the reset 0 goes first:

| cycle | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| `req` | 0101 | 0100 | 0101 | 0101 | 0101 |
| `last` | 0 | 0 | 1 | 1 | 0 |
| `grant` | 0001 | 0001 | 0001 | 0100 | 0001 |

**File:** `labs/15_arbiters/ex/rr_hold.sv`

**Run:**

```bash
scripts/sim.sh labs/15_arbiters/ex/rr_hold.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

Copy the logic of `round_robin.sv`. Add a register `owner` with N bits, which is 0 when nobody has the grant. If `owner` isn't 0, `grant` is `owner`. What goes into `owner` at the clock edge when `last` is 1, and what when it's 0?

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/15_arbiters/ex/rr_hold.sv
module rr_hold #(parameter N = 4) (
  input  logic         clk, rst_n,
  input  logic [N-1:0] req,
  input  logic         last,
  output logic [N-1:0] grant
);
  logic [N-1:0] mask, high, winner;
  logic [N-1:0] owner;                    // 0 if nobody has it

  assign high   = req & mask;
  assign winner = (high != 0) ? high & (~high + 1) : req & (~req + 1);
  assign grant  = (owner != 0) ? owner : winner;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      mask  <= 0;
      owner <= 0;
    end else if (grant != 0) begin
      mask  <= ~(grant | (grant - 1));
      owner <= last ? 0 : grant;
    end
endmodule
```

</details>

### Exercise 3: share a multiplier

**What to build.** Two clients want to multiply numbers with 8 bits. You have one multiplier.

**Rules.**

- Each client gives its two numbers with `valid` and waits for `ready`, as in session 12. In one cycle at most one of them is accepted.
- If at least one client asks, one is accepted. No cycle is wasted.
- If both ask all the time, they take turns.
- One clock edge after a client was accepted, its product is in `p`, and its bit in `p_valid` is 1 for one cycle.
- At most 2700 square microns and 10 ns. A single 8-bit multiplier has 1380 without a time limit.

For example, both clients ask, and client 0 is first:

| cycle | 1 | 2 | 3 |
|---|---|---|---|
| `valid` | 11 | 10 | 00 |
| `ready` of client 0, of client 1 | 1, 0 | 0, 1 | - |
| `p_valid` | 00 | 01 | 10 |
| `p` | - | `a0 * b0` | `a1 * b1` |

**Before you write**, draw it. Where do the multiplexers go, before or after the multiplication?

**File:** `labs/15_arbiters/ex/share_mul.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/15_arbiters/ex/share_mul.sv
scripts/synth.sh labs/15_arbiters/ex/share_mul.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint</summary>

For two clients you don't need the mask. One flip-flop remembers who was served last. If both ask, the other one wins. If only one asks, it wins.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/15_arbiters/ex/share_mul.sv
// budget: 2700 um2, 10 ns, limit 10 ns
module share_mul (
  input  logic        clk, rst_n,
  input  logic [1:0]  valid,
  output logic [1:0]  ready,
  input  logic [7:0]  a0, b0, a1, b1,
  output logic [1:0]  p_valid,
  output logic [15:0] p
);
  logic last;                                   // who was served last
  logic pick;                                   // who is served now

  assign pick  = (valid == 2'b11) ? !last : valid[1];
  assign ready = pick ? 2'b10 : 2'b01;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      last    <= 1;
      p_valid <= 0;
    end else begin
      p_valid <= valid & ready;
      if (valid != 0) last <= pick;
    end

  logic [7:0] x, y;                             // choose first, then multiply once
  assign x = pick ? a1 : a0;
  assign y = pick ? b1 : b0;

  always_ff @(posedge clk)
    if (valid != 0) p <= x * y;
endmodule
```

We got 2187 square microns and 9.97 ns.

What if you write it differently? We tried `p <= pick ? a1 * b1 : a0 * b0;`, with two `*` in the code. The result was also 2187: Genus saw that only one of the products is ever used, and it shared the multiplier. Then we gave each product its own register and chose between them afterwards. Now both products can be needed later, Genus has to build both multipliers, and the area is 4199.

So the tool can do the simple cases for you. Write down the sharing anyway when you depend on it. Then a small change in the code, months later, can't double the area without anybody noticing.

</details>

Next: [session 16, clock domains](06_clock_domains.md)
