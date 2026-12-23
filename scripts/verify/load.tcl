# Read the layout. The RAM is loaded as an abstract view (pins and outline only).
drc off
crashbackups stop
gds noduplicates true
load $env(SRAM)/maglef/$env(RAM_NAME).mag
gds read $env(GDS)
load uart_sram
