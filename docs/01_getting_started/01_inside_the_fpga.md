# Session 1: inside the FPGA

After this session you know what a LUT is, and you have followed five gates from the code to one exact place on the chip.

> **Before you start:** you need Vivado 2022.1 and the files of this course (see the [README](../../README.md)). You don't need the board yet. In the pictures the course is in `D:/fpga_kv260`. If yours is somewhere else, use your own folder.

In the RTL course, synthesis turned your code into gates, and a factory would have made a chip with exactly those gates. An FPGA is a chip that has already been made. Nobody can add a gate to it. So how can it become your circuit?

## A gate is a small table

Take any logic with 6 inputs and 1 output. There are only 64 different inputs, so you can write down the answer for each of them in a table with 64 lines. Put this table into a memory with 64 bits, connect your 6 inputs to its address, and the memory gives the same answers as the gates.

![Logic with six inputs, and a memory with 64 bits that does the same](images/lut.svg)

*Fig. 1. The same function twice. On the right, the inputs choose one of 64 bits.*

This memory is called a **LUT** (look-up table). To change the function you change the 64 bits. The wires and transistors stay as they are.

An FPGA is full of LUTs, with a flip-flop next to each output and wires between all of them. Where wires meet, there are switches, and each switch also has a bit of memory that turns it on or off. The file with all these bits is the **bitstream**. You load it into the chip, and the chip is your circuit until you load another one or switch the power off.

![LUTs, flip-flops, DSPs and memories with wires and switches between them](images/fabric.svg)

*Fig. 2. A small piece of an FPGA. The thick line is one connection: it goes from a flip-flop through two switches to a LUT.*

Some things would need too many LUTs, so the chip has special blocks for them. This is what you find on the KV260:

| Block | How many | What it is for |
|---|---|---|
| LUT | 117,120 | logic, up to 6 inputs each |
| Flip-flop | 234,240 | registers, two for each LUT |
| DSP | 1,248 | multiply and add, 27 × 18 bits |
| Block RAM (BRAM) | 144 | memory, 36 Kbit each |
| UltraRAM (URAM) | 64 | memory, 288 Kbit each |

## Guess first

Open `labs/01_inside/majority.sv`:

```systemverilog
// 1 if at least two of the three inputs are 1
module majority (
  input  logic a, b, c,
  output logic y
);
  assign y = (a & b) | (a & c) | (b & c);
endmodule
```

There are three ANDs and two ORs in the code. How many LUTs will Vivado need? Write your number down before you go on.

## Step 1: make a project

1. Start Vivado. On the start page, click **Create Project**. Click **Next**.

   ![The start page of Vivado](images/start.png)

2. Type the name `first`. For the location, choose the folder `work` in the course folder (make it if it isn't there). Leave the tick at *Create project subdirectory*. Click **Next**.

   ![The name and the location of the project](images/new_name.png)

3. Choose **RTL Project** and click **Next**.
4. Click **Add Files**, go to `labs/01_inside`, click `majority.sv` and then **Open**.

   ![The window that asks for a file](images/add_file.png)

   The file is now in the list. Leave *Copy sources into project* without a tick. Then Vivado works with the file in `labs`, and not with a copy that you forget about. Click **Next**.

   ![The list of files](images/new_sources.png)

5. The next page asks for constraints. We have none today, so click **Next**.
6. Now Vivado wants to know the chip. Click **Boards**, type `kv260` into the search field, and click **Kria KV260 Vision AI Starter Kit**. If the list is empty, click **Refresh** and wait: Vivado gets the board from the internet. Then click **Next**.

   ![Choosing the board](images/new_board.png)

7. Compare your summary with this one and click **Finish**.

   ![The summary of the new project](images/new_summary.png)

## Step 2: look around

![The main window of Vivado](images/window.png)

*Fig. 3. The main window.*

Keep an eye on the **Flow Navigator** on the left. It shows the whole way from the code to the chip, and you go through it from top to bottom. The other parts of the window change with the step you are in.

If you close a part by accident, choose **Layout > Reset Layout** in the menu.

## Step 3: see your code as gates

In the Flow Navigator, under *RTL Analysis*, click **Open Elaborated Design**. If a message comes up, click **OK**.

![The elaborated design with five gates](images/elaborated.png)

*Fig. 4. Vivado has read the code, and nothing more.*

You see three ANDs and two ORs, just as in the code. This picture doesn't depend on the chip. It is a good place to check if Vivado has understood you.

## Step 4: synthesis

Click **Run Synthesis** in the Flow Navigator and then **OK**.

![The window before a run](images/launch.png)

At the top right of the main window you can see that it is working. When it has finished, choose **Open Synthesized Design** and click **OK**. If Vivado asks whether it should close the elaborated design, click **Yes**.

![The window after synthesis](images/synth_done.png)

Now open the schematic with the small button above the netlist.

![The schematic after synthesis: one LUT](images/lut_schematic.png)

*Fig. 5. The same circuit after synthesis.*

The five gates are gone. There is one block with the name `LUT3`, because it uses three inputs. The IBUFs and the OBUF are the amplifiers at the pins of the chip. Was your guess right?

A LUT doesn't care how complicated the function is. With up to 6 inputs, one AND and fifty gates cost the same. On an ASIC you pay for gates. Here you pay for **inputs**.

## Step 5: read the table

Click the LUT in the schematic. Its properties appear on the left. Open the tab **Truth Table**. You may have to make this part of the window bigger, or click its button *Maximize*.

![The LUT and its properties](images/lut_clicked.png)

![The truth table of the LUT](images/truth_table.png)

*Fig. 6. The content of the LUT.*

Eight lines, and four of them have a 1. Read the output column from the bottom to the top: 1110 1000. In hexadecimal this is E8. Now open the tab **Properties** and look for `INIT`: it says `8'hE8`. These are the bits that go into the chip.

## Step 6: find it on the chip

Until now, Vivado knows that it needs a LUT, but not which of the 117,120. The next step chooses one and connects it. This is called **implementation**, and it is the same work as place and route for an ASIC.

1. Click **Run Implementation** and **OK**.
2. When it has finished, choose **Open Implemented Design** and click **OK**. Close the synthesized design if Vivado asks.
3. In the netlist, open **Leaf Cells** and click `y_OBUF_inst_i_1 (LUT3)`. Press **F9**, or choose **View > Fit Selection**.

![The LUT in the device view](images/find_lut.png)

Zoom in with **Ctrl** and the mouse wheel until you see something like this:

![One slice with 8 LUTs and 16 flip-flops](images/slice.png)

*Fig. 7. One slice. Yours can be in another place.*

A **slice** is a group of 8 LUTs and 16 flip-flops. The multiplexers in the middle join LUTs for functions with more than 6 inputs. The long block is the carry chain, a fast path for adders. You will use both in session 5. There are 14,640 slices on this chip, and 14,640 × 8 = 117,120 LUTs.

Now press **Ctrl+0** to see everything.

![The whole chip](images/chip.png)

*Fig. 8. The whole chip. Our circuit is the small white dot.*

The big block on the left is a computer with ARM processors. It is on the same chip, and in part D your circuits will work together with it. The colours on the right are columns of LUTs, DSPs and memories.

> **Can we load this into the board?** Not yet. We haven't said which pins a, b, c and y should use, so Vivado would refuse to write a bitstream. That is the subject of session 2.

## Exercises

### Exercise 1: count LUTs (on paper)

**What to do.** Say how many LUTs each function needs. A LUT has up to 6 inputs.

1. `y = a & b`
2. `y = (a & b & c) | (d ^ e ^ f)`
3. `y = s ? a : b`, all with 1 bit
4. `y = s ? a : b`, where a, b and y have 8 bits
5. an AND of 7 inputs

**Done when** you have five numbers and a reason for each of them.

<details>
<summary>Solution</summary>

1. One.
2. One. It has 6 inputs, and the function doesn't matter.
3. One, with 3 inputs.
4. At most 8, one for each bit of y. (In fact 4 can be enough: a LUT has a second output, so it can hold two functions with no more than 5 different inputs together. Two bits need a0, b0, a1, b1 and s, which is 5.)
5. Two. The first takes 6 inputs. The second takes its result and the seventh input.

</details>

### Exercise 2: what does this LUT do?

Somebody has written the 16 bits of a LUT by hand in `labs/01_inside/ex/mystery.sv`:

```systemverilog
LUT4 #(.INIT(16'h8421)) lut (.I0(a), .I1(b), .I2(c), .I3(d), .O(y));
```

**What to do.** Find out what it does, and describe it in one short sentence.

1. On paper: the input {d, c, b, a} is a number from 0 to 15. It chooses this bit of `16'h8421`. For which numbers is y = 1?
2. Write these numbers in binary and compare the two bits on the left with the two on the right.
3. Check it in Vivado:
   - Click **Add Sources** in the Flow Navigator, choose **Add or create design sources**, and click **Next**. Click **Add Files**, take `mystery.sv` from the folder `ex`, and click **Finish**.
   - Click **PROJECT MANAGER** at the top of the Flow Navigator, so that you see *Sources* again. Click `mystery` with the right mouse button and choose **Set as Top**. The top is the module that Vivado builds.
   - Click **Run Synthesis**. The old results belong to `majority`, so Vivado asks first if it may start again. Click **OK**, and **OK** once more. A critical warning about a *reference checkpoint* that isn't suitable does no harm: Vivado wanted to reuse the old results and starts from zero instead.
   - Open the synthesized design. In the netlist, open **Leaf Cells**, click `lut (LUT4)`, and open its truth table as in step 5.

**Done when** the table in Vivado has its ones in the lines that you found on paper.

<details>
<summary>Hint</summary>

8421 in binary is 1000 0100 0010 0001. Bit 0 is on the right.

</details>

<details>
<summary>Solution</summary>

y is 1 for 0, 5, 10 and 15, which are 0000, 0101, 1010 and 1111 in binary. In all four the left half is the same as the right half. So y is 1 if {d, c} is equal to {b, a}: it compares two numbers with 2 bits.

</details>

### Exercise 3: be the synthesis tool

`labs/01_inside/ex/parity.sv` calculates the XOR of N bits:

```systemverilog
assign y = ^a;
```

**What to do.** Predict the number of LUTs for six sizes, and then measure them.

| N | your guess | Vivado |
|---|---|---|
| 6 | | |
| 7 | | |
| 12 | | |
| 36 | | |
| 37 | | |
| 64 | | |

**Before you run it**, draw N = 12 with LUTs. Each LUT takes up to 6 signals and gives back one.

**Run:** add `parity.sv` to the project and set it as top, as in exercise 2. For each size:

1. Double-click the file in *Sources*, change `N = 6`, and save with **Ctrl+S**.
2. Click **Run Synthesis**. In the window at the end, click **Cancel**.
3. Open the tab **Design Runs** at the bottom and read the column *LUT* in the line `synth_1`.

**Done when** the table is full and you have a formula for N inputs.

<details>
<summary>Hint</summary>

Start with N signals. Each LUT takes away 6 of them and puts one back. How many signals fewer is that? At the end, one signal must be left.

</details>

<details>
<summary>Solution</summary>

| N | 6 | 7 | 12 | 36 | 37 | 64 |
|---|---|---|---|---|---|---|
| LUTs | 1 | 2 | 3 | 7 | 8 | 13 |

Each LUT makes the number of signals smaller by 5, and you have to get from N to 1. So you need (N - 1) / 5 LUTs, rounded up. With 36 inputs, all LUTs are full. One input more costs a whole LUT.

Put `N = 6` back when you have finished.

</details>

## What to remember

- A LUT is a memory with 64 bits. It can be any function of 6 inputs.
- On an FPGA you count inputs, and not gates.
- Synthesis decides which LUTs you need. Implementation decides where they are.
- A slice has 8 LUTs and 16 flip-flops.

Next comes [session 2](02_first_bitstream.md): a design with a clock and pins, all the way to the bitstream.
