add wave /tb_gcd/clk /tb_gcd/start
add wave -divider controller
add wave /tb_gcd/one/state /tb_gcd/one/load /tb_gcd/one/sub_x /tb_gcd/one/sub_y
add wave -divider datapath
add wave -radix unsigned /tb_gcd/one/x /tb_gcd/one/y
add wave /tb_gcd/one/equal /tb_gcd/one/x_larger
add wave -divider outputs
add wave /tb_gcd/done
add wave -radix unsigned /tb_gcd/result
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 110 -valuecolwidth 70
