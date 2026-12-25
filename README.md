# Backend design in depth: from a netlist to a layout

[Tiếng Việt](README.vi.md)

A course for people who can write Verilog and have never made a layout. You take a netlist, turn it into a layout with Cadence Innovus, and check it until it could go to a factory. You also draw two gates by hand, transistor by transistor, because then the messages of the checking tools start to make sense.

It continues where the branch [`rtl-design-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/rtl-design-in-depth) ends. You don't need the files of that course: both netlists are included here.

The process is SKY130, an open 130 nm process. Everything you need from the factory is free.

## What you will be able to do

- plan the size of a block, place RAMs, and build a power grid
- run placement, clock tree and routing step by step, and know what each command does
- read a timing report and repair setup and hold problems
- draw a standard cell by hand and check it
- find and repair DRC errors, and find the reason for an LVS mismatch
- check the finished layout in several corners with PrimeTime

## How the sessions work

Each session takes 1 to 2 hours. You run something, look at the result, and explain it. Three things come back all the time:

- **Guess first.** Write your guess down before you run the command. A wrong guess teaches you more than a right one.
- **Break it.** Many exercises give you a layout with a mistake, or ask you to make one. Reading reports is the most important skill in this job.
- **Solutions are folded.** Click on them after you've tried it.

All numbers in the text are from our own runs. Yours can differ a bit, because small changes in the tools lead to a different placement.

## Start

```bash
mkdir -p ~/WORKSPACE
cd ~/WORKSPACE
git clone -b backend-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git backend_design
```

Then follow the [setup guide](docs/00_setup/01_setup.md). It explains how to install the free tools and how to tell the scripts where your Cadence and Synopsys tools are.

## The sessions

### A. Basics

1. [From gates to a layout](docs/01_basics/01_from_gates_to_layout.md): run the whole flow once and look at the result
2. [The files](docs/01_basics/02_the_files.md): LEF, Liberty, SDC, and what's in them
3. [Innovus](docs/01_basics/03_innovus.md): the window, the database, and four broken inputs
4. [Inside a cell](docs/01_basics/04_inside_a_cell.md): find the transistors in an inverter

### B. Floorplan and power

5. [Size and pins](docs/02_floorplan/01_size.md): how small can the block get?
6. [Placing the RAMs](docs/02_floorplan/02_placing_the_rams.md): one wrong turn makes the wires three times as long
7. [Halo and taps](docs/02_floorplan/03_halo_and_taps.md): space around RAMs, and cells without a function
8. [The power grid](docs/02_floorplan/04_power_grid.md): rings, stripes and rails
9. [Voltage drop](docs/02_floorplan/05_voltage_drop.md): is the grid strong enough?

### C. Placement and clock

10. [Placement](docs/03_place_and_clock/01_placement.md): short wires and crowded places
11. [Timing](docs/03_place_and_clock/02_timing.md): read a report and find the weak gate
12. [The clock tree](docs/03_place_and_clock/03_clock_tree.md): with and without one
13. [Useful skew](docs/03_place_and_clock/04_useful_skew.md): borrow time from a neighbour
14. [Hold](docs/03_place_and_clock/05_hold.md): the error that a slower clock can't repair

### D. Routing

15. [Routing](docs/04_routing/01_routing.md): follow a wire, break it, repair it
16. [Crosstalk](docs/04_routing/02_crosstalk.md): wires that disturb each other
17. [Antennas](docs/04_routing/03_antenna.md): how a wire can destroy a transistor
18. [Small changes at the end](docs/04_routing/04_eco.md): repair a finished layout

### E. Drawing and design rules

19. [Draw an inverter](docs/05_drc/01_draw_a_cell.md): by hand, then a NAND gate on your own
20. [The rules](docs/05_drc/02_rules.md): eight families, and a drawing with six errors
21. [DRC on the chip](docs/05_drc/03_drc_chip.md): find eight hidden mistakes
22. [Density and fill](docs/05_drc/04_density.md): too little metal is an error, too

### F. LVS

23. [LVS on a small cell](docs/06_lvs/01_lvs_small.md): five faulty inverters
24. [LVS on the chip](docs/06_lvs/02_lvs_chip.md): netlists, black boxes, and the usual traps
25. [Five faulty chips](docs/06_lvs/03_lvs_labs.md): opens, shorts, and three others

### G. Project

26. [Your own block](docs/07_project/01_your_block.md): the digit reader of the RTL course, from its netlist
27. [Until it's clean](docs/07_project/02_until_clean.md): repair the timing and run all checks
28. [The last check of the timing](docs/07_project/03_signoff.md): PrimeTime in three corners, and the list before you hand over

## What you need

| Tool | For |
|---|---|
| Cadence Innovus | most sessions |
| Magic, Netgen, KLayout | drawing, DRC, LVS. They are free. |
| Synopsys PrimeTime and Library Compiler | session 28 |

Without any licence you can still do sessions 4, 19, 20 and 23, which only use the free tools.

This course checks the design rules with Magic. A company uses Calibre or a similar program with the rule file of the factory. The way of working is the same, and so are the errors.

I/O pads aren't part of this course. Chapter 6 of the branch [`sky130-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-in-depth) shows how to build a ring of them.

## Folders

| Folder | What's in it |
|---|---|
| `docs/` | the sessions, their pictures, and the sources of the [figures](docs/figures/README.md) |
| `docs/vi` | the Vietnamese guides. `python scripts/lib/check_translation.py` lists those that no longer match the English ones |
| `design/` | the netlists `dot4` and `reader` with their constraints |
| `labs/` | files for the exercises |
| `scripts/` | the commands of this course, and the steps of the flow in `scripts/flow` |
| `work/` | results of the tools. Git ignores this folder. |
