add wave /tb_reader/clk /tb_reader/rst_n
add wave -divider "reset inside"
add wave /tb_reader/dut/rst_sync_n
add wave -divider inputs
add wave /tb_reader/in_valid /tb_reader/in_ready
add wave -radix unsigned /tb_reader/pixel
add wave -divider outputs
add wave /tb_reader/out_valid
add wave -radix unsigned /tb_reader/result
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 110 -valuecolwidth 70
