# Read the layout into Magic. A RAM is loaded as an abstract view: only its pins and its outline.
drc off
crashbackups stop
gds noduplicates true
if {$env(HAS_RAM) ne "0"} { load $env(SRAM)/maglef/$env(RAM_NAME).mag }
gds read $env(GDS)
load $env(TOP)
