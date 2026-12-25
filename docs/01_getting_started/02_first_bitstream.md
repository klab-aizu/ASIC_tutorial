# Session 2: from RTL to the bitstream

After this session you have a file that turns the FPGA on your board into a circuit of your own: a blinking LED. On the way you simulate it, give it a clock from the processor, and connect it to a pin.

> **Before you start:** you have done [session 1](01_inside_the_fpga.md) and know how to make a project. The files are in `labs/02_bitstream`. You still don't need the board. You load the file in session 3.

## Where does the clock come from?

Last time we had only gates. A blinking LED needs a clock. On many FPGA boards you take it from a pin with an oscillator. On the KV260 it usually comes from the **processor system** (PS), the block with the ARM processors on the left side of the chip. It can send up to four clocks to the FPGA part, together with a reset.

![The processor system gives a clock and a reset to our circuit](images/system.svg)

*Fig. 1. What we build. The big box is the chip.*

The FPGA part is often called **PL** (programmable logic). You will see both names, PS and PL, in every window from now on.

So we need three things:

| File | What it is | Who writes it |
|---|---|---|
| `blink.sv` | our circuit | we do |
| `ps_wrapper` | the processor system | Vivado, after a few clicks |
| `top.sv` | puts the two together | we do |

## The circuit

```systemverilog
// The LED changes every HALF cycles. With 100 MHz and HALF = 50 million, that is once in half a second.
module blink #(
  parameter HALF = 50_000_000
) (
  input  logic clk, rst_n,
  output logic led
);
  logic [$clog2(HALF)-1:0] count;

  always_ff @(posedge clk)
    if (!rst_n) begin
      count <= 0;
      led   <= 0;
    end else if (count == HALF - 1) begin
      count <= 0;
      led   <= ~led;
    end else
      count <= count + 1;
endmodule
```

A clock of 100 MHz has 100 million cycles in a second. The LED should be on for half a second and off for half a second, so the counter goes up to 50 million.

**Guess first:** how many flip-flops is that? Write your number down.

## Step 1: make the project

1. On the start page, click **Create Project** and **Next**.

   ![The start page of Vivado](images/start.png)

2. Give it the name `blink` and put it into the folder `work`. Click **Next**, choose **RTL Project**, and click **Next**.
3. Click **Add Files** and take `blink.sv` and `top.sv` from `labs/02_bitstream`. You can hold **Ctrl** and choose both together. Click **Next**.
4. This time we have constraints. Click **Add Files**, take `top.xdc`, and click **Next**.

   ![The list of constraint files](images/xdc_file.png)

5. Choose the board as in session 1: **Boards**, search for `kv260`, click the name. Then **Next** and **Finish**.

## Step 2: add the testbench

A testbench is not a part of the chip, so Vivado keeps it in another list.

1. Click **Add Sources** in the Flow Navigator and choose **Add or create simulation sources**. Click **Next**.

   ![Adding a simulation source](images/add_sim.png)

2. Click **Add Files**, take `tb_blink.sv`, and click **Finish**.
3. In *Sources*, open the small arrows in front of `top`, `Simulation Sources` and `sim_1`.

![The files of the project](images/missing_ps.png)

*Fig. 2. The red question mark is a module that Vivado can't find.*

`top.sv` uses a module `ps_wrapper` that nobody has made yet. We make it in step 4. The simulation of `blink` doesn't need it.

4. Click `tb_blink` with the right mouse button and choose **Set as Top**. Take the one under *Simulation Sources*.

## Step 3: simulate

Nobody wants to simulate 50 million cycles to see one change. This is why `HALF` is a parameter: the testbench sets it to 5.

1. In the Flow Navigator, click **Run Simulation** and then **Run Behavioral Simulation**.
2. Look for `RESULT: PASS` in the Tcl Console.

   > Vivado stops after 1000 ns, and this test is shorter. Many later ones are longer. If you see no line with `RESULT`, click **Run All** (F3) in the toolbar **once**, and look again. When the test has ended with `$finish`, don't click it any more: the clock would run forever, and you'd have to stop it with **Break**.

![The simulation has finished](images/sim.png)

3. Open the tab *Untitled 1* above the code. These are the waves. Click the button *Zoom Fit* to see all of them.

![The waves of the blinking LED](images/wave.png)

*Fig. 3. Count the clock cycles between two changes of `led`. There are 5.*

4. Close the simulation with the small cross at the right end of the blue line **SIMULATION**, and click **OK**. You don't have to save the waves.

If something is wrong here, repair it now. Later you will wait for minutes to see the effect of a change, and in a simulation it is seconds.

## Step 4: add the processor system

The processor system is drawn in a **block design**, a diagram in which you put finished blocks and connect them.

1. Click **Create Block Design** in the Flow Navigator. Type the name `ps`. The name matters, because `top.sv` looks for `ps_wrapper`. Click **OK**.

   ![A name for the block design](images/new_bd.png)

2. Click the plus in the empty diagram.

   ![The empty diagram](images/bd_empty.png)

3. Type `zynq` and double-click **Zynq UltraScale+ MPSoC**.

   ![Searching for the processor system](images/add_ip.png)

4. A green line appears. Click **Run Block Automation**.

   ![The processor system in the diagram](images/ps_added.png)

   Leave the tick at *Apply Board Preset* and click **OK**. Vivado now sets hundreds of options for this board, such as the type of the memory chips. This is the reason why we have chosen a board and not only a chip.

   ![The board preset](images/automation.png)

5. Double-click the block to open its settings. Open the page **PS-PL Configuration**, then *PS-PL Interfaces* and *Master Interface*. Remove both ticks. These are connections for data between the processors and the FPGA. We use them in part D. If you leave them on, they want a clock, and Vivado reports an error.

   ![Switching off two interfaces](images/ps_axi.png)

6. Stay in this window and look at the clock. Open **Clock Configuration**, the tab **Output Clocks**, then *Low Power Domain Clocks* and *PL Fabric Clocks*. PL0 is our clock, and it has 100 MHz. You don't have to change anything. Click **OK**.

   ![The clock for the FPGA](images/ps_clock.png)

   The last column says 99.999 MHz. The clock is made by dividing a faster one, and this is as close as it gets. For our LED it makes no difference.

7. Click the pin `pl_clk0` with the right mouse button and choose **Make External**. Do the same with `pl_resetn0`.

   ![Making a pin external](images/make_external.png)

   Now the diagram has two outputs, `pl_clk0_0` and `pl_resetn0_0`. Vivado adds the last `_0` by itself, and `top.sv` uses these names.

8. Click **Validate Design**. It should say that there are no errors or critical warnings. Then click **Save**.

   ![The finished diagram](images/bd_done.png)

9. Our `top.sv` can't use a diagram, but it can use a module. Open the tab **Sources**, click `ps` with the right mouse button, and choose **Create HDL Wrapper**.

   ![The menu of the block design](images/wrapper_menu.png)

   Leave *Let Vivado manage wrapper and auto-update* and click **OK**.

   ![The question about the wrapper](images/wrapper.png)

Look at `top` in *Sources* again. The question mark is gone.

![All modules are there](images/hierarchy.png)

*Fig. 4. `top` has two parts now: the processor system and `blink`.*

## Step 5: read the constraints

In *Sources*, open *Constraints* and double-click `top.xdc`:

```tcl
# Pin 1 of the Pmod connector J2
set_property PACKAGE_PIN H12      [get_ports led]
set_property IOSTANDARD  LVCMOS33 [get_ports led]
```

An XDC file says what the RTL can't say. The first line chooses the pin of the chip. The second one chooses the voltage and the kind of signal: LVCMOS33 is normal logic with 3.3 V. Both have to fit the board. The FPGA doesn't know what is on the other side of the wire, and a wrong voltage can break something.

The KV260 has a connector for small modules, the **Pmod** J2. These are its signals:

| Pmod pin | 1 | 2 | 3 | 4 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|
| Pin of the chip | H12 | E10 | D10 | C11 | B10 | E12 | D11 | B11 |

(Pins 5 and 11 are ground, and pins 6 and 12 are 3.3 V.)

The clock isn't in our XDC file. The processor system has its own constraints, and they already say that `pl_clk0` has 100 MHz.

## Step 6: make the bitstream

1. Click **Generate Bitstream**, almost at the bottom of the Flow Navigator. Vivado notices that nothing has been built yet and offers to do all the steps before it. Click **Yes**, and then **OK**.
2. Wait. This takes several minutes the first time, because Vivado also has to synthesize the processor system. The top right corner of the window tells you which step it is in.
3. When it has finished, choose **Open Implemented Design** and click **OK**.

   ![The bitstream is ready](images/bit_done.png)

![The finished design](images/implemented.png)

*Fig. 5. The finished design, with its timing at the bottom.*

Before you believe any design, look at the tab **Timing**. The line at the bottom must say *All user specified timing constraints are met*. The number next to *Worst Negative Slack* is the time that is left in the slowest path: the clock gives us 10 ns, and 7.589 ns are left. If it is negative, the circuit is too slow for the clock and may do anything. Session 9 is about this window.

And your guess for the flip-flops? Open the tab **Design Runs** and read the column *FF* in the line `impl_1`. It is 27: the counter needs 26 bits, because 2^26 is about 67 million and 2^25 is only 33 million, and `led` needs one more.

## Where is the file?

| File | Folder in `work/blink` | What for |
|---|---|---|
| `top.bit` | `blink.runs/impl_1` | the bitstream, about 7.8 MB |
| `ps.hwh` | `blink.gen/sources_1/bd/ps/hw_handoff` | describes the block design for the software on the board |

The bitstream has the same size for every design on this chip, for one LED or for a full chip. It always holds all the bits of all LUTs and switches. Most of them are 0 here.

You take both files to the board in session 3.

## Prepare an LED

The KV260 has a few LEDs, but none of them is connected to the FPGA part. DS35 and DS36 belong to the processors, and DS34 only shows that a design has been loaded. So you need an LED of your own for the Pmod. This is a small job to do by yourself before session 3.

You can take a finished Pmod module with LEDs and plug it into J2. Or you connect one LED with a resistor and three wires:

![An LED with a resistor between pin 1 and pin 5 of the Pmod](images/led.svg)

*Fig. 6. From pin 1 through the resistor and the LED to ground, which is pin 5.*

1. Find pin 1 of J2. Pmod connectors have a mark for it on the board. If you look into the connector, the standard puts pin 1 at the top right, and pins 5 and 6 on the left.
2. Check it with a multimeter before you connect anything. Switch the board on and measure between pin 6 and pin 5. You must see 3.3 V. If you don't, you are at the wrong end.
3. Switch the board off and pull out the power cable.
4. Connect pin 1 to the resistor, the resistor to the long leg of the LED, and the short leg to pin 5 (ground).
5. Look at it once more. Pin 6 with its 3.3 V is next to pin 5, and the two must never touch.

> **Why the resistor?** An LED takes as much current as it can get, and that can damage it and the pin of the chip. With 330 ohm and a red LED (about 2 V) it is (3.3 - 2) / 330, which is about 4 mA. That is enough to see the light. Don't use less than 330 ohm.

For the walking light in exercise 3 you need the same thing four times, at the pins 1 to 4. All four can share the ground pin.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| `ps_wrapper` still has a question mark | the block design has another name | make a new one with the name `ps`, or change the name in `top.sv` |
| an error about a port `pl_clk0_0` | the pin isn't external, or it has another name | compare with the picture in step 4 |
| an error about `maxihpm0_fpd_aclk` | one of the two AXI interfaces is still on | step 4, number 5 |
| the simulation starts with `top` | the wrong module is the top | step 2, number 4 |

For everything else, open the tab **Messages** and read the first error, and not the last one. The others are often only consequences of it.

## Exercises

### Exercise 1: numbers (on paper)

**What to do.** Answer without Vivado.

1. The LED should change 5 times in a second. What is `HALF`?
2. How many bits does the counter have then?
3. Somebody forgets the parameter in the testbench. `led` has to change once. How long is the simulated time, and why does nothing happen after *Run Behavioral Simulation*? (Vivado stops after 1000 ns.)
4. The clock is 99.999 MHz and not 100 MHz. After how many hours is the LED one second behind a perfect clock?

**Done when** you have a number for each question.

<details>
<summary>Solution</summary>

1. 100 million / 5 = 20 million.
2. 25, because 2^24 is about 16.8 million, which is too small, and 2^25 is about 33.6 million.
3. 50 million cycles of 10 ns are half a second. In 1000 ns there are only 100 cycles, so the counter comes to about 100 and `led` never changes.
4. The error is 0.001 in 100, or 1 in 100,000. So it takes 100,000 seconds, which is almost 28 hours.

</details>

### Exercise 2: a walking light

**What to build.** Four LEDs, and only one of them is on. It walks from `led[0]` to `led[3]` and back again, one step every `STEP` cycles.

| Step | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| `led` | 0001 | 0010 | 0100 | 1000 | 0100 | 0010 | 0001 | 0010 |

**Rules.**

- During the reset, `led` is 0001.
- Each LED at the end is on for one step only, as in the table.
- `STEP` is a parameter. The testbench uses 4.

**Before you write**, think about what the circuit has to remember. If `led` is 0010, where does it go next? Can you know this from `led` alone?

**File:** `labs/02_bitstream/ex/walk.sv`. The testbench `tb_walk.sv` is in the same folder.

**Run:**

1. Click **Add Sources**, choose *Add or create design sources*, and add `ex/walk.sv`.
2. Do it once more with *Add or create simulation sources* and `ex/tb_walk.sv`.
3. Under *Simulation Sources*, set `tb_walk` as top.
4. Click **Run Simulation** and **Run Behavioral Simulation**.

If you change `walk.sv` while the simulation is open, save it and click **Run > Relaunch Simulation** in the menu.

**Done when** the Tcl Console says `RESULT: PASS`.

<details>
<summary>Hint 1</summary>

At 0010 the light can go left or right, so you need one more flip-flop for the direction.

</details>

<details>
<summary>Hint 2</summary>

If the light stays at the end for two steps, you change the direction one step too late. Change it when the light goes **to** the last LED, and not when it is already there.

</details>

<details>
<summary>Solution</summary>

```systemverilog
module walk #(
  parameter STEP = 25_000_000
) (
  input  logic       clk, rst_n,
  output logic [3:0] led
);
  logic [$clog2(STEP)-1:0] count;
  logic                    back;      // 1: on the way back to led[0]

  always_ff @(posedge clk)
    if (!rst_n) begin
      count <= 0;
      led   <= 4'b0001;
      back  <= 0;
    end else if (count == STEP - 1) begin
      count <= 0;
      led   <= back ? led >> 1 : led << 1;
      if (led[2] && !back) back <= 1;    // the next step reaches led[3]
      if (led[1] &&  back) back <= 0;    // the next step reaches led[0]
    end else
      count <= count + 1;
endmodule
```

</details>

### Exercise 3: four pins

**What to do.** Bring the walking light to the pins 1, 2, 3 and 4 of the Pmod, and make the bitstream.

1. Choose **File > Project > Save As** and take the name `walk`. The bitstream of `blink` stays where it is, and you need it in session 3.
2. Change `top.sv`: `led` has 4 bits, and `walk` takes the place of `blink`.
3. Change `top.xdc`. Each bit needs its own pin. In an XDC file you write one bit as `[get_ports {led[0]}]`, with the curly brackets.
4. Click **Generate Bitstream**. Vivado sees that the files are newer and starts again from the synthesis.

**Done when** the bitstream is ready and all timing constraints are met. The files are in `work/walk`, and you can load them in session 3 in the same way as `blink`.

**Put the files back.** Both projects use the same `top.sv` and `top.xdc`, and the next sessions need the version with one LED. Close the project, open a terminal in the course folder (on Windows, *Git Bash*), and type:

```bash
git checkout labs/02_bitstream/top.sv labs/02_bitstream/top.xdc
```

This throws away your changes in these two files. If you want to keep them, copy the files into `work` first.

<details>
<summary>Solution</summary>

```systemverilog
module top (
  output logic [3:0] led
);
  logic clk, rst_n;

  ps_wrapper ps (
    .pl_clk0_0    (clk),
    .pl_resetn0_0 (rst_n)
  );

  walk walk (.clk, .rst_n, .led);
endmodule
```

```tcl
set_property PACKAGE_PIN H12      [get_ports {led[0]}]
set_property PACKAGE_PIN E10      [get_ports {led[1]}]
set_property PACKAGE_PIN D10      [get_ports {led[2]}]
set_property PACKAGE_PIN C11      [get_ports {led[3]}]
set_property IOSTANDARD  LVCMOS33 [get_ports led]
```

</details>

### Exercise 4: forget a line

**What to do.** Find out what Vivado does when a constraint is missing. You will meet this error again, so it's good to have seen it once on purpose.

1. Open the project `blink`. Put a `#` in front of the line with `IOSTANDARD` in `top.xdc`, and save.
2. Guess: in which step does Vivado stop? Synthesis, implementation, or the bitstream?
3. Click **Generate Bitstream**. When it fails, open the tab **Messages** and read the error.
4. Take the `#` away again, and generate the bitstream once more. You need it in session 3.

**Done when** you know the step, and you can say in your own words what the message wants.

<details>
<summary>Solution</summary>

Synthesis and implementation run to the end, with the same timing as before. Vivado stops only at the bitstream:

```
[DRC NSTD-1] Unspecified I/O Standard: 1 out of 1 logical ports use I/O standard (IOSTANDARD)
value 'DEFAULT', instead of a user assigned specific value. (...) Problem ports: led.
```

The last words are the important ones: they name the port. Vivado doesn't know which voltage the board has at this pin. A wrong guess could damage something, so it refuses to guess.

The message also shows a command that turns the error into a warning. Don't use it. Write the missing line.

</details>

## What to remember

- On the KV260 the clock for your circuit comes from the processor system.
- Simulate first, with small parameters.
- The XDC file says which pin and which voltage. Each port needs both.
- After each implementation, check that the timing is met.

Next comes [session 3](03_the_board.md): the board.
