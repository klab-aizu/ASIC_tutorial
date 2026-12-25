# Session 3: Your first hour in Innovus

After this session you can load a design in Innovus, move around in the window, and find mistakes in the input files before they cost you a day.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`.

## 1. Load the design

Run only the first step of the flow, then open what it has saved:

```bash
pnr.sh run import to=1
pnr.sh open import
```

![Innovus after the import](images/import.png)

*Fig. 1. The RAMs and the cells have no place yet, so there are only empty rows. Innovus chose the size on its own. We change it in step 2.*

Innovus has two faces: the window, and the terminal in which you started it. The terminal shows `innovus 1>` and waits for commands. Each button in the window runs a command, too, and Innovus writes all of them into the file `open.cmd`. So if you don't know the name of a command, click on the button and look into this file.

| Do this | With |
|---|---|
| see everything | `f` |
| zoom in on an area | drag with the right mouse button |
| zoom out, zoom in | `Shift` + `z`, `z` |
| move | arrow keys |
| properties of the selected thing | `q` |
| cancel the current tool | `Esc` |
| measure a distance | `k`, then click twice. `Shift` + `k` deletes the rulers |

## 2. What the first step does

Open `scripts/flow/1_import.tcl` in an editor. It's a list of commands in the language Tcl. The first part tells Innovus where the files of session 2 are:

```tcl
set init_verilog $env(NETLIST)
set init_top_cell $DESIGN
set init_lef_file [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef]
set init_mmmc_file $env(FLOW)/view.tcl
init_design
```

The technology LEF has to be the first one, because the others use its layers.

Next, every gate has to know which net is its supply. In the netlist, there's no supply at all. These lines connect it by the names of the pins:

```tcl
globalNetConnect VPWR -type pgpin -pin VPWR -inst *
globalNetConnect VGND -type pgpin -pin VGND -inst *
```

The RAMs call their supply pins `vccd1` and `vssd1`, so there's a line for these as well. If you forget them, nobody complains until the LVS, and then you have two RAMs without a supply.

### Views

The file `view.tcl` describes when the chip has to work. It puts four things together:

| Part | What it is | Ours |
|---|---|---|
| library set | the delays of the cells | slow hot, slow cold, fast cold |
| RC corner | the wires | one cap table, at 100 and at -40 degrees |
| constraint mode | the SDC file | `func` |
| analysis view | one of each | `setup_slow`, `setup_cold`, `hold_fast` |

From now on Innovus calculates each path several times, and always shows you the worst one. In a real project there can be 50 views.

## 3. Check before you go on

The last lines of the step write three reports. Read them every time you get a new netlist. In a second terminal:

```bash
cd ~/WORKSPACE/backend_design
less work/pnr/import/rpt/check_netlist.rpt
less work/pnr/import/rpt/check_timing.rpt
```

(`q` closes `less`.) In the first report, search for the lines that end with a number. Most of them should be zero. There are a few which are not, and that's fine:

| Line | Ours | Why it's fine |
|---|---|---|
| `Output Floating nets (No FanOut)` | 68 | outputs of flip-flops and RAMs that nobody uses |
| `Dont use cells in design` | 1 | the RAM. The tool should not add more of them. |

The second report lists parts of the circuit without a timing check:

| Warning | Ours | Why it's fine |
|---|---|---|
| `constant_clock_pin` | 4 | the second port of each RAM is switched off, its clock is 0 |
| `ideal_clock_waveform` | 2 | there is no clock tree yet |
| `no_drive` | 2 | we didn't say what drives the pin `clk` |

"Fine" is something you have to find out once for each line. When the next netlist arrives, you compare the numbers with the old ones.

## 4. Four broken inputs

Now it's your turn. `break.sh` makes faulty copies of our files. There are four, and each has one mistake that happens in real projects. The import finishes in all four cases. Innovus doesn't stop, and that's the dangerous part.

Prepare the first one:

```bash
break.sh 1
```

It prints the command for the import. Copy it and run it:

```bash
pnr.sh run broken1 to=1 netlist=work/broken/in1.v sdc=work/broken/in1.sdc
```

Then look for the mistake. You have three places to search:

1. The two reports in `work/pnr/broken1/rpt`. Compare them with those of your good run:

   ```bash
   diff work/pnr/import/rpt/check_netlist.rpt work/pnr/broken1/rpt/check_netlist.rpt
   ```

2. The errors in the log:

   ```bash
   grep -E "^\*\*ERROR" work/pnr/broken1/run.out
   ```

3. The warnings. There are hundreds, so count them by their number, and compare with the good run:

   ```bash
   grep -oE "^\*\*WARN: \([A-Z]+-[0-9]+\)" work/pnr/broken1/run.out | sort | uniq -c
   ```

> **Guess first:** the timing summary of the broken run looks exactly like the good one. Which kind of mistake can hide like that?

<details>
<summary>Answer: input 1</summary>

The net `n_275` has no driver any more. One gate in the netlist is a `nand2_3`, and the library has no such cell. There are only 1, 2, 4 and 8. The log says so in a warning, `IMPVL-346`:

```
Module 'sky130_fd_sc_hd__nand2_3' is instantiated in the netlist, but is not defined in the LEF files.
```

Innovus takes it as an empty box. A box without a function has no delay, so its paths aren't checked at all. The slack doesn't get worse. In a real project this happens when the synthesis used another version of the library.

</details>

Now do the same with 2, 3 and 4. Write down three things for each: in which report you saw it, what's wrong, and what would have happened if nobody had noticed.

<details>
<summary>Answer: input 2</summary>

`check_netlist.rpt` says `Floating Instance terminals 1`, and names it: the input `csb0` of `u_ram_x`. This is the pin that switches the RAM on. It isn't connected, so on the real chip it would take any value, and the RAM would sometimes work. The timing looks perfect.

</details>

<details>
<summary>Answer: input 3</summary>

The log has errors that begin with `TCLCMD`:

```
**ERROR: (TCLCMD-917): Cannot find 'ports' that match 'clock' (File design.sdc, Line 4).
```

The SDC file asks for a port `clock`, but ours is called `clk`. So there's no clock, and without a clock there's nothing to check. The summary shows a slack of 0.000 and no path that is too slow. `check_timing.rpt` has about 1800 lines instead of 40, one for each point without a clock. If a slack is exactly zero, or if there are no paths at all, be suspicious.

</details>

<details>
<summary>Answer: input 4</summary>

This one you can see: the slack is about -8.4 ns, and 411 paths are too slow. Somebody wrote a period of 1 ns instead of 10. When all paths are too slow at once, look at the constraints before you look at the circuit.

There is a second mistake in the same file. `check_timing.rpt` has a new warning about inputs without a delay. The line `set_input_delay` is missing, so nobody checks the paths from the pins to the first flip-flops.

</details>

## Exercise: a check of your own

**What to do.** Reading reports by eye doesn't work for long. Write a small script `check_import.sh NAME` that prints `ok` or `BAD` for a run, and finds all four mistakes.

**Rules.** Use only the files in `work/pnr/NAME`. It must say `ok` for the run `import`.

**Before you write:** choose one number or word for each mistake. Which one is zero in the good run?

**File:** `work/check_import.sh`

**Run.**

```bash
for n in import broken1 broken2 broken3 broken4; do bash work/check_import.sh $n; done
```

**Done when** you see one `ok` and four times `BAD`, with a reason.

<details>
<summary>Hint</summary>

`grep -c WORD FILE` counts the lines with a word. The four things to count are `IMPVL-346`, `Floating Instance terminals  0`, `TCLCMD-917`, and the word in the new warning of input 4.

</details>

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# check_import.sh NAME
D=$TUT_ROOT/work/pnr/$1; bad=
grep -q "IMPVL-346" $D/run.out && bad="$bad unknown-cell"
grep -q "Floating Instance terminals  0" $D/rpt/check_netlist.rpt || bad="$bad floating-input"
grep -q "TCLCMD-917" $D/run.out && bad="$bad wrong-name-in-sdc"
grep -q "no_input_delay" $D/rpt/check_timing.rpt && bad="$bad no-input-delay"
if [ -z "$bad" ]; then echo "$1 ok"; else echo "$1 BAD:$bad"; fi
```

A script that finds all four mistakes prints this:

```
import ok
broken1 BAD: unknown-cell
broken2 BAD: floating-input
broken3 BAD: wrong-name-in-sdc no-input-delay
broken4 BAD: no-input-delay
```

</details>

## What to remember

- Innovus continues with bad input. You have to look.
- Read the netlist check and the timing check after each import, and compare them with the last good one.
- A slack that looks too good can mean that nothing is checked.
- Every button is a command, and all commands are in the `.cmd` file.

Next: [Session 4, inside a cell](04_inside_a_cell.md)
