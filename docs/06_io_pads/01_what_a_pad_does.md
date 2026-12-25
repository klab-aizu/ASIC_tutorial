# What a pad does

After this guide you know what is inside an I/O pad, which supplies it needs, and why there are more supply pads than you might expect.

So far the design ends at small metal pins on the edge of the core. No wire from a package fits on them, and a spark from your finger would destroy the first transistor behind them. A real chip has a ring of I/O cells around the core.

## Four jobs in one cell

1. Contact: the bond pad is a metal square of about 60 x 60 µm. A gold or copper wire connects it to the package.
2. Drive: the output has to charge the wires on a circuit board, 10 pF or more. That is about a thousand times the load of a gate in the core.
3. Level: the core runs at 1.8 V and the board at 3.3 V. The pad translates between them. (It works with other voltages too. Our timing check takes the libraries for 3.0 V in the slow corner and 5.5 V in the fast one, to be on the safe side.)
4. Protection: large diodes and clamps lead a static discharge into the supply before it reaches the core.

![The four jobs inside one pad](images/four_jobs.svg)

*Fig. 1. Inside an I/O pad: (1) contact to the package, (2) strong output, (3) level shifters between 3.3 V and 1.8 V, (4) protection against electrostatic discharge.*

![The GPIO pad, with its bond pad under the upper metal on the left](images/pad_layout.png)

This is `sky130_ef_io__gpiov2_pad_wrapped`, turned on its side. It is 80 x 211 µm. All the logic of our design would fit into it more than twice. The regular rows on the left are the large output transistors and the protection. The lines on the right edge are its connections to the core.

To see it yourself, run the chip flow of this chapter first. Then open the layout with `scripts/verify/view.sh work/chip_pnr/out/uart_sram_chip.gds`, and choose the cell with Show As New Top.

## The supplies

| Net | Voltage | Use |
|---|---|---|
| `VCCD`, `VSSD` | 1.8 V and ground | the core, and the logic inside the pads |
| `VDDIO`, `VSSIO` | 3.3 V and ground | the strong output transistors |
| `VDDA`, `VSSA` | 3.3 V and ground | the analog part of the pads |
| `VDDIO_Q`, `VSSIO_Q` | 3.3 V and ground | a quiet copy for the input circuits |
| `VCCHIB`, `VSWITCH` | 1.8 V and 3.3 V | extra supplies for the input buffer and the analog switches |

Why several grounds? When an output switches, a large current flows for a moment through the thin wire to the package. Its voltage jumps. If the inputs used the same ground, they could take this jump for a signal.

The chip gets twelve pads: the four signals, two each for `VCCD` and `VSSD`, and one each for `VDDIO`, `VSSIO`, `VDDA` and `VSSA`. The core supply has two of each kind, on opposite sides, so that the current has a shorter way.

![All cells of the ring](images/ring_map.svg)

*Fig. 2. The pad ring. The signal pads are 80 µm wide, the supply pads 75 µm. `VCCD` is 1.8 V, `VDDIO` and `VDDA` are 3.3 V, and the `VSS` pads are ground. The narrow black cells are the connection cells, and spacers fill the gaps between the cells.*

## The files

The chip with pads is a second design, `uart_sram_chip`. The core from the earlier chapters is inside it, unchanged. Its files are in `design/chip/` and `scripts/chip/`, and the results go to `work/chip_*`, so nothing you did before gets overwritten.

## Exercises

1. The core is 560 x 480 µm, and the chip is 1064 x 984 µm. What part of the chip area is the core?
2. Our design has four signals. How many signal pads could the chip have before it had to grow? A side has about 580 µm between the corners.
3. What does a designer mean by a "pad limited" chip?

<details>
<summary>Answers</summary>

1. 0.269 of 1.047 mm², or 26%.
2. A signal pad is 80 µm wide, so 7 fit on a side, 28 in total. The 8 supply pads (75 µm each) need some of these places, so about 20 are left for signals.
3. The pads decide its size, not the logic. Our chip is like that: with a smaller core it would still need a ring for twelve pads and four corners.

</details>

Next: [use a pad](02_use_a_pad.md)
