suppress_message {RC-005 RC-008}   ;# wires to the RAM, explained in docs/05_timing_power/01_first_session.md
source $env(TUT_ROOT)/scripts/primetime/load.tcl
update_timing -full
