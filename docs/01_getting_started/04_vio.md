# Session 4: buttons and LEDs on the screen

The KV260 has no buttons and no LEDs for our circuit. After this session you have both, on the screen of your computer. You click a button in Vivado, and a real circuit in the FPGA reacts.

> **Before you start:** the board runs, and you can load a design with Jupyter ([session 3](03_the_board.md)). You need the Vivado project `blink` from [session 2](02_first_bitstream.md), and the micro-USB cable between J4 and your computer. The files are in `labs/04_vio`.

## What a VIO is

Vivado has a finished block with the name **VIO** (virtual input/output). You put it into your design, next to your own circuit. It talks to Vivado over the USB cable.

![The VIO sits between Vivado and our circuit](images/vio.svg)

*Fig. 1. The names are from the side of the VIO. What our circuit sends out is an input for the VIO.*

The connection uses **JTAG**, an old standard for looking into chips. It is slow. Vivado reads the values about twice in a second, while our circuit makes 100 million steps in the same second. For buttons and lamps this is good enough. If you want to see each clock cycle, you need the ILA from session 12.

## The circuit

`press.sv` has a button and a total. Each press adds `step` to the total.

```systemverilog
// Each press of the button adds step to the total.
module press (
  input  logic       clk, rst_n,
  input  logic       btn,
  input  logic [3:0] step,
  output logic [7:0] total
);
  logic btn_old;                         // the button one cycle ago

  always_ff @(posedge clk)
    if (!rst_n) begin
      btn_old <= 0;
      total   <= 0;
    end else begin
      btn_old <= btn;
      if (btn && !btn_old) total <= total + step;
    end
endmodule
```

**Guess first:** what happens if you leave out `btn_old` and write only `if (btn)`? Think about how long a finger stays on a button, and how long a clock cycle is.

A quick click takes about a tenth of a second. That is 10 million clock cycles, and the circuit would add `step` in each of them. So we need the moment in which the button **goes** from 0 to 1. The circuit remembers the button from one cycle ago. If it was 0 and is now 1, somebody has just pressed it.

![Finding the start of a press](images/edge.svg)

*Fig. 2. The button is pressed for 5 cycles, but the total changes only once.*

This is called **edge detection**. You need it each time something slow, such as a person or a program, starts something in your circuit.

`top_vio.sv` connects everything as in Fig. 1. Open it and compare. It still has `blink` in it, so your LED on the Pmod goes on working if you have one.

## Step 1: copy the project

You don't have to draw the processor system again. Take the project from session 2 and give it a new name.

1. Open the project `blink`.
2. In the menu, choose **File > Project > Save As**. Type the name `vio` and click **OK**.

   ![A new name for the project](images/save_as.png)

3. Click **Add Sources**, choose *Add or create design sources*, and add `press.sv` and `top_vio.sv` from `labs/04_vio`. Click **Finish**.
4. Simulate `press` before you build anything. Click **Add Sources** again, choose *Add or create simulation sources*, and add `tb_press.sv`. Set it as top under *Simulation Sources* and run the simulation, as in session 2. This test needs 2070 ns, and Vivado stops after 1000, so click **Run All** (F3) once. Now you must see `RESULT: PASS`. Close the simulation.

## Step 2: make the VIO

1. Click **IP Catalog** in the Flow Navigator. This is the list of the finished blocks in Vivado. Type `vio` into the search field and double-click **VIO (Virtual Input/Output)**.

   ![The VIO in the IP Catalog](images/catalog.png)

2. Leave the name `vio_0`, because `top_vio.sv` uses it. Type 2 for the input probes and 2 for the output probes.

   ![The number of probes](images/vio_general.png)

3. Open the tab **PROBE_IN Ports**. `PROBE_IN0` gets 8 bits, and `PROBE_IN1` stays at 1.

   ![The widths of the inputs](images/vio_in.png)

4. Open the tab **PROBE_OUT Ports**. `PROBE_OUT1` gets 4 bits and the initial value `0x1`.

   ![The widths of the outputs](images/vio_out.png)

5. Click **OK**, and then **Generate** in the next window.
6. In *Sources*, click `top_vio` with the right mouse button and choose **Set as Top**. If you don't find this line in the menu, wait until *Updating* has disappeared, and try again.

   ![The new top module](images/top.png)

7. Click **Generate Bitstream**, then **Yes** and **OK**. When it is ready, choose **Open Hardware Manager**. You need it in step 4.

   ![The bitstream is ready](images/open_hw.png)

## Step 3: load the design

> **Stop! Don't click *Open target* in Vivado yet.** When Linux has nothing to do, it lets the ARM processors sleep. If Vivado opens the JTAG connection in this moment, the whole board can freeze. It happened to our board, and only pulling the plug helped. So first we tell Linux to stay awake.

1. In Jupyter, make a folder `vio` and upload the two files, as in session 3:

   | From `work/vio` | New name |
   |---|---|
   | `vio.runs/impl_1/top_vio.bit` | `vio.bit` |
   | `vio.gen/sources_1/bd/ps/hw_handoff/ps.hwh` | `vio.hwh` |

2. Make a new notebook in this folder, and run this cell first:

   ```python
   from glob import glob
   for name in glob('/sys/devices/system/cpu/cpu*/cpuidle/state*/disable'):
       open(name, 'w').write('1')
   ```

   Linux shows many of its settings as small files. This cell writes a 1 into the file `disable` for each kind of sleep of each processor. It lasts until the next start of the board, so **run this cell again after each start**.

3. Load the design in the next cell:

   ```python
   from pynq import Overlay
   ol = Overlay('vio.bit')
   ol.is_loaded()
   ```

   ![No sleep, and the design is loaded](images/sleep.png)

## Step 4: connect Vivado

1. In the Hardware Manager, click **Open target** in the green line and choose **Auto Connect**.

   ![Connecting Vivado with the board](images/open_target.png)

   Vivado finds the chip and the VIO in it. A window `hw_vio_1` opens on the right.

2. Click the plus in this window. Click the line `hw_vio_1`, which means all the signals below it, and then **OK**.

   ![The signals of the VIO](images/add_probes.png)

   Vivado shows the names from your code. It knows them from the file `top_vio.ltx`, which it has made together with the bitstream. `led_OBUF` is `led`: the synthesis has put an output buffer behind it, and the signal has got its name from that.

3. Look at `led_OBUF`. Its value changes between 0 and 1. This is `blink`, in the real chip.

Now make it look like a real board:

4. Click `btn` with the right mouse button and choose **Active-High Button**.

   ![Turning a signal into a button](images/btn_menu.png)

5. Click `led_OBUF` with the right mouse button and choose **LED**. Take gray for the low value and green for the high value.

   ![The colors of the LED](images/led.png)

6. Click `total` with the right mouse button and choose **Radix > Unsigned Decimal**.

## Step 5: play

1. Click the button of `btn` three times. `total` counts 1, 2, 3.
2. Click the small arrow in the line `step`, type `5`, and click **OK**.
3. Press the button again.

![The total after four presses](images/total.png)

*Fig. 3. Three times 1 and once 5. The arrows in the column Activity show that a value has changed.*

4. Hold the button for a few seconds. **Guess first:** what does `total` do?

It changes once, when you press. That is the edge detection.

5. When you have finished, click the cross at the right end of the blue line **HARDWARE MANAGER** to close the connection.

## What does it cost?

Open the implemented design and look at the utilization, or read it in the tab *Design Runs*:

| Design | LUTs | Flip-flops | Worst slack |
|---|---|---|---|
| `blink` (session 2) | 20 | 27 | 7.589 ns |
| `blink`, `press` and the VIO | 593 | 1087 | 6.994 ns |

Almost all of this is the VIO and its connection to JTAG. On this chip it is only half a percent. Still, take it out when the design is finished. It is a tool, and not a part of your circuit.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| the board doesn't answer any more, also not in the terminal | the processors were asleep when Vivado connected | pull the plug, start again, and run the first cell before you connect |
| *Auto Connect* finds nothing | no USB cable at J4, or a cable that can only charge | try another cable |
| Vivado finds the chip but no VIO | another design is in the FPGA | load `vio.bit` again, then click the chip with the right button and choose **Refresh Device** |
| `total` doesn't change when you press | `step` is 0 | type another number |
| an error about the pins of `led` | `top.xdc` still has the four LEDs of exercise 3 in session 2 | put the old file back, as described there |
| an error about `vio_0` in the synthesis | the VIO has another name, or other widths | compare with the pictures in step 2 |
| a critical warning about a *reference checkpoint* | Vivado wanted to use results from `blink` to save time, and they don't fit | nothing, it does the full synthesis instead |

## Exercises

### Exercise 1: numbers (on paper)

**What to do.** Answer without the board.

1. You forget the edge detection. `step` is 1, and you hold the button for exactly 1 ms. By how much does the counter go up? What does the 8-bit `total` show at the end if it was 0?
2. `step` is 15 and `total` is 0. How many presses are needed until `total` is smaller than before?
3. The LED of `blink` changes twice in a second, and Vivado also reads about twice in a second. What would you see on the screen if the LED changed 1000 times in a second?
4. Why does the circuit not need a synchronizer for `btn`, although the button comes from another computer? (Look at the ports of `vio_0`.)

**Done when** you have an answer for each question.

<details>
<summary>Solution</summary>

1. 1 ms has 100,000 cycles, so 100,000 is added. The total shows the remainder after dividing by 256: 100,000 = 390 x 256 + 160, so you see 160.
2. 18. After 17 presses it is 255, the largest number with 8 bits. The next one gives 270, and 270 - 256 = 14.
3. Some values that look random. Vivado only takes a sample from time to time. The arrow in the column *Activity* still tells you that the signal changes between the samples.
4. The VIO has the input `clk`, and its outputs come from flip-flops with this clock. The VIO does the change between the clocks inside. For a real button on a pin you would need a synchronizer.

</details>

### Exercise 2: a dice

**What to build.** While the button is pressed, `value` runs through 1, 2, 3, 4, 5, 6 and starts again with 1. When you let go, it stays.

| Cycle | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|---|
| `btn` | 0 | 1 | 1 | 1 | 1 | 1 | 1 | 0 | 0 |
| `value` | 1 | 1 | 2 | 3 | 4 | 5 | 6 | 1 | 1 |

**Rules.**

- After the reset, `value` is 1.
- It never shows 0 or 7.

**Before you write**, decide: do you need the edge detection here? And why does nobody have to add a random number?

**File:** `labs/04_vio/ex/dice.sv`. The testbench `tb_dice.sv` is in the same folder.

**Run:** add both files to the project, `dice.sv` as a design source and `tb_dice.sv` as a simulation source. Set `tb_dice` as top under *Simulation Sources*, then **Run Simulation**, **Run Behavioral Simulation** and **Run All**.

**Done when** the Tcl Console says `RESULT: PASS`.

<details>
<summary>Hint</summary>

It is a counter with an enable. The special case is 6.

</details>

<details>
<summary>Solution</summary>

```systemverilog
module dice (
  input  logic       clk, rst_n,
  input  logic       btn,
  output logic [2:0] value
);
  always_ff @(posedge clk)
    if (!rst_n)
      value <= 1;
    else if (btn)
      value <= (value == 6) ? 1 : value + 1;
endmodule
```

You don't need the edge detection, because here the circuit should do something in every cycle of the press. It goes around about 17 million times in a second. Nobody can choose the moment so exactly, so the result looks random.

</details>

### Exercise 3: play with it

**What to do.** Bring the dice to the board.

1. In `top_vio.sv`, replace `press` with `dice`. The VIO still wants 8 bits at `probe_in0`, and `value` has only 3. Fill it with zeros: `{5'b0, value}`.
2. Generate the bitstream, copy the two files to the board with the names `dice.bit` and `dice.hwh`, and load them from a notebook in a new folder `dice`. Has the board been switched off since the last time? Then don't forget the cell against the sleep.
3. Connect Vivado and roll the dice 12 times. If it is still connected from before, right-click the chip and choose **Refresh Device**. Write the numbers down.

In the list of signals you also find five with the name `<const0>`. These are the five zeros in front of `value`. Click them and remove them with the minus.

**Done when** you have 12 numbers, all of them from 1 to 6.

**Think about it:** how could you test whether the dice is fair? Is clicking by hand enough?

<details>
<summary>Solution</summary>

```systemverilog
  logic [2:0] value;

  dice dice (.clk, .rst_n, .btn, .value);

  vio_0 vio (
    .clk        (clk),
    .probe_in0  ({5'b0, value}),
    .probe_in1  (led),
    .probe_out0 (btn),
    .probe_out1 (step)
  );
```

`step` now goes nowhere. Leave the wire `logic [3:0] step;` in the file, so that you don't have to make a new VIO.

We rolled ours 60 times with a small script. All numbers were from 1 to 6. The 3 came 14 times and the 4 only 5 times, and even this can be pure chance.

With 12 rolls you can't say much about a dice. You need many hundreds, and nobody wants to click so often. In part D a Python program on the board can do this for you.

</details>

## What to remember

- The VIO gives you buttons and lamps on the screen, for any design.
- A press lasts millions of clock cycles. If something should happen once, find the edge.
- Switch off the sleep of the processors before you connect Vivado to the running board.
- VIO is slow. It shows samples, and not each cycle.

This is the end of part A. You can bring a design from the code to the board, and look into it. In part B you learn how your code becomes LUTs, DSPs and memories, and how to write code that fits this chip. It starts with [session 5](../02_rtl_for_fpgas/05_code_to_luts.md), and you don't need the board for it.
