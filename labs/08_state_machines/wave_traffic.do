add wave /tb_traffic/clk /tb_traffic/car
add wave /tb_traffic/dut/state
add wave -radix unsigned /tb_traffic/dut/timer
add wave /tb_traffic/main_light /tb_traffic/side_light
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 110 -valuecolwidth 80
