# The I/O pads

So far the design ends at small metal pins on the edge of the core. A chip that goes into a package needs bond pads, which are large enough for a wire, and circuits that protect the inside from static electricity. SKY130 has ready-made I/O cells for this in `sky130_fd_io`.

We put them around the core as a second design, `uart_sram_chip`. The files are in `design/chip/` and `scripts/chip/`, and the results go to `work/chip_*`, so the earlier chapters still work as they are.

## Two supply voltages

The core runs at 1.8 V and the pads talk to the outside at 3.3 V. The main supplies are:

| Net | Use |
|---|---|
| `VCCD`, `VSSD` | 1.8 V and ground for the core |
| `VDDIO`, `VSSIO` | 3.3 V and ground for the pad drivers |
| `VDDA`, `VSSA` | 3.3 V and ground for the analog part of the pads |

The chip has 12 pads: four signals, two each for `VCCD` and `VSSD`, and one for each of the others.

## One cell, two directions

`sky130_ef_io__gpiov2_pad_wrapped` can be an input or an output, depending on how you tie its control pins. `design/chip/pads.v` does this in two small modules:

| Pin | `pad_in` | `pad_out` |
|---|---|---|
| `DM` (drive mode) | `001` | `110` |
| `OE_N` (0 = drive the pad) | 1 | 0 |
| `INP_DIS` (1 = input off) | 0 | 1 |

`uart_sram_chip.v` then connects three `pad_in`, one `pad_out` and the core. The supply pads aren't in the Verilog. Innovus adds them later.

Take care with the pins that end in `_H`, such as `ENABLE_H`. They belong to the 3.3 V side, so a 1.8 V tie cell must not drive them. The pad has two outputs for this, `TIE_HI_ESD` and `TIE_LO_ESD`, and we wire them back to the `_H` pins of the same pad.

This ties the pads on permanently. The pad also has pins to hold it in a safe state while the supplies come up, and using those takes a power-on reset circuit. We don't have one, so the power-up order of this chip is not protected.

## Simulate and synthesize

```bash
scripts/chip/run_sim.sh rtl
scripts/chip/run_synth.sh
```

The first command runs the same testbench as before, this time through the pads. It should end with `RESULT: PASS (173 reply bytes checked)`.

Synthesis takes about 20 seconds and prints a slack of 7390 ps. In `design/constraints/uart_sram_chip.sdc` the load on `txd` is now 10 pF, because the pad has to drive a trace on a circuit board. The slowest path goes from the `txd` register through the output pad, which needs 7 ns by itself.

Next: [build the pad ring](02_pad_ring.md)
