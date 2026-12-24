# What you will build

After this guide you know the whole way from Verilog to a chip layout, and what each chapter adds to it.

## The chip

It is a small memory that you can reach over a serial cable. A PC sends an address and four bytes, and the chip stores them. Later it sends only the address, and gets the four bytes back. Inside are a UART, a controller and 1 KB of RAM.

The logic has fewer than 500 cells, so each tool finishes in seconds or minutes. You can afford to break things and start again. The RAM makes it realistic: it is a finished block that you have to place, supply with power, and route around.

## The way

```mermaid
flowchart TD
    A["Verilog (RTL)"] -->|"ModelSim: does it do the right thing?"| B["Verilog, tested"]
    B -->|"Genus: synthesis"| C["Netlist: a list of gates"]
    C -->|"Innovus: place and route"| D["Layout, wire data, delays"]
    D -->|"ModelSim: with real delays"| E["Checked layout (GDS)"]
    D -->|"Magic, Netgen: DRC and LVS"| E
    D -->|"PrimeTime: timing and power"| E
```

The name of the whole process is RTL to GDSII. RTL is the kind of Verilog you write, and GDSII is the file format a factory wants.

| Chapter | You start with | You get | Time for the tools |
|---|---|---|---|
| [1. RTL simulation](../01_rtl_simulation/01_design.md) | Verilog | the certainty that it works | seconds |
| [2. Synthesis](../02_synthesis/01_what_synthesis_does.md) | Verilog, constraints | a netlist | half a minute |
| [3. Place and route](../03_place_and_route/01_import.md) | the netlist | a layout | 4 minutes |
| [4. Verification](../04_verification/01_gate_simulation.md) | the layout | proof that it matches the netlist and the rules | 1 minute |
| [5. Timing and power](../05_timing_power/01_first_session.md) | the layout | the final timing, a repair, and a tenth of the power | 1 minute, and 6 for the power lab |
| [6. I/O pads](../06_io_pads/01_what_a_pad_does.md) | the core | a chip with a pad ring | 5 minutes |

The tools are quick. Reading reports and thinking about them takes the time, about half a day for each chapter.

## How the guides work

You do every step by hand first, mostly in the window of the tool. Then a script does the same thing in one go. The later chapters need the result of the script, so run it even if your own attempt worked.

The numbers in the guides come from our own runs. Yours should be the same or very close, because the tools give the same result for the same input. If a number is far off, stop and find out why before you go on.

At the end of each guide there are exercises. The answers are hidden, so that you can try first. Several guides are labs with planted mistakes. If you only read those, you miss the best part.

## What you should know

- Some Verilog. You should be able to read an `always @(posedge clk)` block.
- What a flip-flop is, and what the setup time means. The synthesis chapter goes over it again.
- A few Linux commands:

| Command | What it does |
|---|---|
| `cd folder`, `cd ..` | go into a folder, go back up |
| `ls` | list the files |
| `less file` | read a file. `/word` searches, `q` quits |
| `grep word file` | print all lines with that word |
| `tail -20 file` | print the last 20 lines, useful for logs |
| Ctrl+C | stop the running program |
| Tab | complete a file name |

The commands inside Genus, Innovus and PrimeTime are in a language called Tcl. You will pick it up on the way. For the start, it is enough to know that `set x 5` stores a value, `$x` reads it, and `[command]` puts the result of a command into another one.

Next: [get the tools running](02_environment.md)
