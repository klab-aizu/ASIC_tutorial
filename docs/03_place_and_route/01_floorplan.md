# Floorplan and power

Run the whole flow first. It takes about three minutes, and you can then open each step and look at it while you read.

```bash
source scripts/setup/env.sh
scripts/innovus/run.sh
```

```
setup slack (ns): 8.075
hold slack (ns): 0.157
No DRC violations were found
No Violations Found
Layout: work/pnr/out/uart_sram.gds
```

The commands are in `scripts/innovus/pnr.tcl`, and the script saves the design after every main step. `open.sh` loads one of them in the Innovus window:

```bash
scripts/innovus/open.sh 1_power
```

Press `f` to fit the chip in the window. The check boxes on the right show and hide each layer. Type `exit` at the prompt to close Innovus.

## Place the RAM

```tcl
floorPlan -site unithd -s 560 480 16 16 16 16
placeInstance u_ram 80 95 R0 -fixed
addHaloToBlock 8 8 8 8 u_ram
```

The core is 560 µm by 480 µm, with 16 µm around it for the power ring. The RAM takes about 480 µm by 398 µm of that.

![Floorplan with the RAM and the empty cell rows](images/floorplan.png)

This is the floorplan with the metal hidden. The small yellow squares on the edge of the RAM are its pins. Most of the ones we use are along the bottom, so we pushed the RAM into the top right corner and left the free space below and to the left of it.

The red band around the RAM is the halo, where Innovus may not place cells. It leaves room to route to the RAM pins.

The four yellow arrows on the left are `clk`, `rst_n`, `rxd` and `txd`. The two at the bottom are the `VPWR` and `VGND` pins.

## Tap cells

```tcl
addEndCap -preCap ${CELL}decap_3 -postCap ${CELL}decap_3 -prefix ENDCAP
addWellTap -cell ${CELL}tapvpwrvgnd_1 -cellInterval 26 -checkerBoard -prefix WELLTAP
```

SKY130 standard cells have no connection to the well or the substrate inside them. Tap cells provide it, so they have to be spread over all the rows before the real cells go in. If you leave them out, the wells float and the chip can latch up.

## Power

![Power ring, stripes and cell rails](images/power.png)

`addRing` puts `VPWR` and `VGND` around the core, on met5 at the top and bottom and met4 at the sides. `addStripe` adds vertical met4 stripes in the logic area and horizontal met5 stripes over the whole chip, including the RAM. The RAM uses met4 inside, so only met5 can cross it.

`sroute` then draws the thin met1 rails that feed the cells, and connects the RAM's own supply pins.

Those pins have different names from the ones on the standard cells, so the script has to say which net they belong to:

```tcl
foreach p {VPWR VPB vccd1} { globalNetConnect VPWR -type pgpin -pin $p -inst * }
foreach p {VGND VNB vssd1} { globalNetConnect VGND -type pgpin -pin $p -inst * }
```

If you forget `vccd1` and `vssd1`, the RAM has no power. The simulation and the timing reports won't show it.

You may see white crosses at the sides of the RAM when you open this step. They mark the ends of the met1 rails, which stop at the halo.

Next: [cells, clock and routing](02_place_clock_route.md)
