# Read the chip layout with the RAM and the I/O cells as abstract views (pins and outline only)
drc off
crashbackups stop
gds noduplicates true
load $env(SRAM)/maglef/$env(RAM_NAME).mag
foreach f [glob $env(IO)/maglef/sky130_ef_io__*.mag] { load $f }
gds read noblocks.gds
load uart_sram_chip
