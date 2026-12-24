add wave /tb_packet/number /tb_packet/clk /tb_packet/in_valid
add wave -radix unsigned /tb_packet/in
add wave -divider inside
add wave /tb_packet/dut/state
add wave -radix unsigned /tb_packet/dut/left /tb_packet/dut/sum
add wave -divider outputs
add wave /tb_packet/done /tb_packet/ok
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 110 -valuecolwidth 70
