# Session 12: find an error on the running chip

The simulation says PASS. The timing is fine. On the board it goes wrong, about once in 150 million cycles. At 100 MHz, that is every one or two seconds. In this session you catch such an error with the ILA, a block that records the signals inside the FPGA.

> **Before you start:** you need the board, the USB cable at J4, and the project `blink` from [session 2](../01_getting_started/02_first_bitstream.md). You have used the VIO in [session 4](../01_getting_started/04_vio.md), so you know how to connect Vivado, and **why Linux must stay awake first**. The files are in `labs/12_ila`.

## What an ILA is

With the VIO you see a value about twice in a second. The **ILA** (integrated logic analyzer) sees every clock cycle. It writes your signals into a block RAM, again and again, and always keeps the newest cycles. When something happens that you have described before, the **trigger**, it stops. Then Vivado reads the memory over JTAG and draws the waves.

![The ILA next to your circuit](images/ila.svg)

*Fig. 1. The recording runs at full speed. Only the reading over JTAG is slow, and that doesn't matter.*

It works like a dash camera in a car. The camera always records, and after a crash you can watch the minutes **before** it.

## The circuit with an error

`traffic.sv` sends the numbers 0, 1, 2, 3 and so on through a FIFO. The sender and the receiver both make random pauses. At the end, the circuit compares each number with the one that must come next. If it is wrong, `error` is 1 for one cycle, and `errors` counts it.

The LED goes on after the first error and stays on.

1. Look at `fifo.sv` for a minute. Do you see the mistake? If you do, don't tell anybody and go on. In a real design it hides in thousands of lines.
2. Open the project `blink`, choose **File > Project > Save As**, and take the name `ila`.
3. Add `random.sv`, `fifo.sv`, `traffic.sv` and `top_ila.sv` as design sources, and `tb_traffic.sv` as a simulation source.
4. Set `tb_traffic` as top of the simulation and run it with **Run All**. It simulates one million cycles, and that takes a few seconds:

```text
RESULT: PASS
```

One million cycles are only a hundredth of a second on the chip. The FIFO has 16 places, and the receiver is faster than the sender, so the FIFO is almost never full. Our simulation never got there.

## Step 1: choose the signals

You have to say which signals you want to see before the implementation. In `traffic.sv` it is already done:

```systemverilog
  (* mark_debug = "true" *) logic        in_valid, in_ready, out_valid, out_ready;
  (* mark_debug = "true" *) logic [15:0] in_data, out_data;
```

`mark_debug` does two things: the synthesis keeps the signal with its name, and Vivado offers it for the ILA.

1. Set `top_ila` as top and click **Run Synthesis**. When it is ready, choose **Open Synthesized Design**.
2. Click **Set Up Debug** in the Flow Navigator, below *Open Synthesized Design*. Click **Next**.
3. You see the marked signals, and next to them the clock that Vivado has found for them. Click **Next**.

   ![The signals for the ILA](images/debug_nets.png)

4. *Sample of data depth* is the number of cycles that the ILA records. Leave it at 1024. Click **Next** and **Finish**.

   ![The depth of the recording](images/debug_depth.png)

   Vivado draws the new block into the schematic:

   ![The ILA in the schematic](images/ila_sch.png)

5. Save with **Ctrl+S**, and click **OK** in the message about the synthesis. Vivado wants to write its choice into an XDC file. Choose **Create a new file** and take the name `debug`. Don't take `top.xdc`: your project `blink` uses the same file, and it has no signals with these names.

   ![A new file for the ILA](images/save_debug.png)

6. Click **Generate Bitstream**. When it is ready, choose **Open Hardware Manager**.

## Step 2: load the design

1. In Jupyter, make a folder `ila` and upload two files:

   | From `work/ila` | New name |
   |---|---|
   | `ila.runs/impl_1/top_ila.bit` | `ila.bit` |
   | `ila.gen/sources_1/bd/ps/hw_handoff/ps.hwh` | `ila.hwh` |

2. Make a notebook, and run the cell that keeps Linux awake. You need it after each start of the board. Without it the board can freeze in the next step.

   ```python
   from glob import glob
   for name in glob('/sys/devices/system/cpu/cpu*/cpuidle/state*/disable'):
       open(name, 'w').write('1')
   ```

3. Load the design:

   ```python
   from pynq import Overlay
   ol = Overlay('ila.bit')
   ol.is_loaded()
   ```

4. In Vivado, click **Open target** and **Auto Connect**. A window for the ILA opens.

   ![The window of the ILA](images/ila_window.png)

## Step 3: look without a trigger

Click the button with the two arrows, **Run trigger immediate**. The ILA doesn't wait for anything and records the next 1024 cycles.

![1024 cycles of normal work](images/ila_now.png)

*Fig. 2. A part of the recording. Everything is fine here.*

This is a real recording from the chip, with each clock cycle. The numbers are hexadecimal. At first you see only green, because 1024 cycles are too many for one screen. Click on a place in the wave, and then a few times on the magnifier with the plus. Vivado zooms to your click.

Follow a number: `4b21` stands at `in_data` in cycle 424, and one cycle later it comes out at `out_data`. But with this button you would need a lot of luck to hit the error.

## Step 4: set a trap

1. In the window **Trigger Setup**, click the plus and add the signal `error` (its full name is `traffic/error`). Set *Value* to `1`.

   ![The trigger](images/ila_trigger.png)

2. In **Settings**, set *Trigger position in window* to `900`. Then you get 900 cycles before the error, and 124 after it.

   **Guess first:** why do we want so many cycles before it?

3. Click **Run trigger** (the single arrow). The status goes to *Waiting for Trigger*. After a few seconds the ILA has caught an error, and the waves appear.

![The error is caught](images/ila_error.png)

*Fig. 3. The red line is the trigger.*

## Step 5: go back to the reason

The error shows up where the wrong number comes **out** of the FIFO. The reason is earlier.

1. Click on the red line and zoom in. Look at `out_data`: in Fig. 3, `4c12` comes after `4c10`. The number `4c11` is missing. You will see another number, because you catch another error.
2. Go to the left and search for this number in `in_data`. There you find the moment in which it went in, or should have.

![The moment in which a number gets lost](images/ila_reason.png)

*Fig. 4. The real mistake, 22 cycles before the error.*

In cycle 878, `4c11` stands at `in_data`. `in_valid` and `in_ready` are both 1, so the sender is allowed to go on, and in the next cycle it already sends `4c12`. But look at `count`. It is `10`, and in hexadecimal this is 16. The FIFO is full! In the same cycle, `out_ready` is 1 and a number leaves. After that, `count` goes down to `0f`. If `4c11` had gone in, it would still be `10`.

Why does the error come so late? 16 older numbers were in the FIFO, and they had to come out first.

Now look at the code again:

```systemverilog
  assign in_ready  = !full || out_ready;      // if one number leaves, there is a place for a new one
  assign write     = in_valid && !full;
```

The two lines don't agree. When the FIFO is full and a number leaves in the same cycle, `in_ready` says "give it to me", but `write` says no. The sender believes that its number has arrived, and goes on with the next one. The number is lost.

The idea in the comment is good. Only `write` has to follow it:

```systemverilog
  assign write     = in_valid && in_ready;
```

3. Change the line, generate the bitstream again, load it, and set the trap again. Now the ILA stays at *Waiting for Trigger*. Give it a minute: before, it never took longer than a few seconds.

## What does it cost?

| Part of `top_ila` | LUTs | Flip-flops | BRAM | Worst slack |
|---|---|---|---|---|
| our circuit | 93 | 126 | 0 | |
| the ILA | 944 | 1521 | 1.5 | |
| the way to JTAG (`dbg_hub`) | 426 | 741 | 0 | |
| everything together | 1466 | 2388 | 1.5 | 6.598 ns |

The ILA is ten times as big as the circuit that it looks at. On this chip it is still only a bit more than 1 %. The memory grows with the number of signals and with the depth: 42 signals x 1024 cycles need 1.5 BRAM.

When the design is finished, take the ILA out. Open the synthesized design, go to the window *Debug*, delete `u_ila_0` and save. Or delete its lines in the XDC file.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| the board freezes when you connect | the processors were asleep | pull the plug, start again, and run the first cell before you connect |
| Vivado finds the chip but no ILA | another design is in the FPGA, or the clock of the ILA doesn't run | load `ila.bit`, then right-click the chip and choose **Refresh Device** |
| a signal is not in the list of *Set Up Debug* | the synthesis has removed it or given it another name | put `mark_debug` in front of it in the code |
| the trigger never comes | the condition is wrong, or there is really no error | test the trigger first with something that happens often, for example `out_valid` |
| the timing gets worse with the ILA | many wires go to one block | fewer signals, or set *Input pipe stages* to 1 or 2 |
| old signal names in the ILA window | the file with the names (`top_ila.ltx`) belongs to an older bitstream | right-click the chip, **Refresh Device**, and choose the right `.ltx` |

## Exercises

### Exercise 1: which trigger? (on paper)

**What to do.** The ILA has 1024 cycles. Say which trigger and which position in the window you would take.

1. A state machine sometimes hangs in the state `WAIT` and never comes out.
2. Somebody writes to address 0x40, and you want to see what happens after that.
3. An error comes 5000 cycles after its reason.

**Done when** you have an answer for all three.

<details>
<summary>Solution</summary>

1. "The state is `WAIT`" would also stop at each normal visit. Add a counter to your design that counts the cycles in this state. If a normal visit takes at most 50 cycles, trigger when the counter reaches 500, with the position near the end of the window. Then you still see how the state machine went into `WAIT`.
2. Trigger on `write == 1 && address == 0x40`, with the position near the start of the window, for example 50.
3. The window is too short. Take a deeper memory (8192), or add a check to the circuit that sees the problem nearer to its reason.

</details>

### Exercise 2: a testbench that finds it

**What to do.** The ILA is the last help. It is better if the simulation finds the error. `labs/12_ila/ex/tb_fifo.sv` tests the FIFO with 10,000 cycles and says PASS, although the FIFO is wrong. Change the testbench so that it finds the mistake.

**Rules.**

- Change only the testbench, and don't simulate more than 10,000 cycles.
- Don't look for this one mistake. Bring the FIFO into all its states: empty, full, and in between.

**Before you write**, run it as it is, and read the line about full and empty. What was never tested?

**File:** `labs/12_ila/ex/tb_fifo.sv`

**Run:** simulate it with `labs/12_ila/fifo.sv`, first with the mistake and then with the repaired line. You have already repaired `fifo.sv` in step 5, so write `!full` into the line again for the first run.

**Done when** you see `RESULT: FAIL` with the mistake and `RESULT: PASS` with the repaired FIFO.

<details>
<summary>Hint</summary>

The receiver is always faster than the sender. Let it be slow for some time.

</details>

<details>
<summary>Solution</summary>

```systemverilog
      // 1000 cycles with a slow receiver, then 1000 cycles with a fast one
      in_valid  = ($urandom_range(99) < 50);
      out_ready = ($urandom_range(99) < ((n / 1000) % 2 ? 75 : 25));
```

Our run was full in 2436 cycles and found 294 errors. With the repaired FIFO it passes.

Random tests are good, but look at what they reach. For each FIFO, count how often it was full. If the answer is 0, you have not tested it.

</details>

## What to remember

- The ILA records each clock cycle inside the running chip. You need `mark_debug` in the code and a new bitstream.
- Trigger on what you can see, and then go back in time to the reason.
- A check in the circuit, like `error` here, makes a good trigger.
- After the repair, ask yourself why the simulation didn't find it, and change the testbench.

This is the end of part C. Your circuits are fast and you can look into them. In [part D](../04_with_the_arm/13_axi_lite.md) they start to work together with the ARM processor.
