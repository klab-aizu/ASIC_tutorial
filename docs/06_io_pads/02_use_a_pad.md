# Use a pad

After this guide you can set up a pad as an input or an output, and you know what the other modes do.

There is only one signal pad in SKY130, and it can do everything. Its control pins decide what it is.

## Try all the modes

`design/labs/tb_pad.v` has one pad and nothing else. Run it:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
scripts/chip/lab_pad.sh
```

```
OE_N = 0: the chip drives the pad
  DM    OUT=0  OUT=1
  000   HiZ    HiZ
  001   HiZ    HiZ
  010   St0    Pu1
  011   Pu0    St1
  100   St0    HiZ
  101   HiZ    St1
  110   St0    St1
  111   Pu0    Pu1
```

`DM` is the drive mode, three bits. The columns show what you would measure at the bond pad. `St` is a strong transistor, `Pu` is a resistor of a few kΩ, and `HiZ` means that nobody drives the pad.

| `DM` | Name | Use |
|---|---|---|
| `000` | off | analog signals |
| `001` | input only | `clk`, `rst_n`, `rxd` |
| `010` | strong 0, weak 1 | an input with a pull-up resistor, for a button |
| `011` | weak 0, strong 1 | the same with a pull-down |
| `100` | open drain | buses that several chips share, such as I²C |
| `101` | open source | rare |
| `110` | strong output | `txd` |
| `111` | weak output | slow signals with little noise |

![Four of the eight drive modes](images/drive_modes.svg)

*Fig. 1. The output stage in four of the eight drive modes. A switch closes only for the value of `OUT` next to it.*

The second part of the output has the pad as an input:

```
DM = 001, OE_N = 1: the board drives the pad
  PAD=0  IN=0
  PAD=1  IN=1
  PAD=1  IN=0  with INP_DIS = 1
Both drive: DM = 110, OUT = 0, and the board sends 1
  PAD=StX  IN=x
```

`INP_DIS` turns the input buffer off. In the last case, the chip pulls the pad to 0 and the board pulls it to 1. The simulator shows an X. On a real board, a large current flows until one of the two breaks.

`scripts/chip/lab_pad.sh gui` shows the same run as a waveform, in the Wave tab.

## The two modules

`design/chip/pads.v` uses this for two small modules:

| Pin | `pad_in` | `pad_out` |
|---|---|---|
| `DM` | `001` | `110` |
| `OE_N` (0 = drive the pad) | 1 | 0 |
| `INP_DIS` (1 = input off) | 0 | 1 |

`uart_sram_chip.v` connects three `pad_in`, one `pad_out` and the core. You don't find the supply pads in the Verilog. They have no signals, so Innovus adds them later.

## Pins that end in `_H`

`ENABLE_H`, `HLD_H_N` and three others belong to the 3.3 V side. If you tie such a pin to 1 in the usual way, synthesis takes a 1.8 V cell for it, and 1.8 V is not a clear 1 for a 3.3 V circuit. The simulation would still pass, because Verilog has no voltages.

The pad has two outputs for this, `TIE_HI_ESD` and `TIE_LO_ESD`. We wire them back to the `_H` pins of the same pad:

![A tie cell gives 1.8 V, the output of the pad gives 3.3 V](images/tie_loop.svg)

*Fig. 2. Tying a 3.3 V input to 1: (a) wrong, a tie cell gives only 1.8 V, (b) right, with the output that the pad has for this.*

```verilog
.ENABLE_H(hi), .HLD_H_N(hi), .ENABLE_VDDA_H(hi), .ENABLE_INP_H(lo), .ENABLE_VSWITCH_H(lo),
...
.TIE_HI_ESD(hi), .TIE_LO_ESD(lo)
```

This way the pads are always on. The `_H` pins could also hold a pad in a safe state while the supplies come up. That takes a power-on reset circuit, and we don't have one, so nothing protects the start of this chip.

## Simulate and synthesize the chip

```bash
scripts/chip/run_sim.sh rtl
scripts/chip/run_synth.sh
```

The first command runs the testbench of the core through the pads. It should end with `RESULT: PASS (173 reply bytes checked)`.

Synthesis takes about 20 seconds and prints a slack of 7390 ps. In `design/constraints/uart_sram_chip.sdc`, the load on `txd` is now 10 pF for the board. The slowest path goes from the register of `txd` through the output pad, which needs 7 ns by itself.

## Exercises

1. An I²C bus has a resistor to 3.3 V on the board, and every chip may only pull the line to 0. Which mode do you need, and how do you send a 1?
2. Change the pad of `txd` in `pads.v` to `DM = 001` and run the RTL simulation. What happens? Change it back afterwards.
3. A button connects a pad to ground when somebody presses it. Which values of `DM`, `OE_N` and `OUT` do you choose, so that you don't need a resistor on the board?

<details>
<summary>Answers</summary>

1. `100`, open drain. For a 1 you set `OUT` to 1. The pad lets go, and the resistor pulls the line up.
2. The test fails. In this mode the pad doesn't drive anything, so no reply gets out of the chip.
3. `DM = 010`, `OE_N = 0`, `OUT = 1`. The pad pulls the line to 1 weakly, and the button is strong enough to pull it to 0. `INP_DIS` has to be 0, so that you can read it.

</details>

Next: [build one side of the ring](03_build_one_side.md)
