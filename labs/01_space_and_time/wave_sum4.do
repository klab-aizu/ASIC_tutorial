add wave -divider "one number per clock"
add wave /tb_sum4/clk /tb_sum4/start
add wave -radix unsigned /tb_sum4/x /tb_sum4/sum_time
add wave -divider "all at once"
add wave -radix unsigned /tb_sum4/a /tb_sum4/b /tb_sum4/c /tb_sum4/d /tb_sum4/sum_space
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 120 -valuecolwidth 60
