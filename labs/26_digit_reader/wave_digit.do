add wave /tb_digit/clk
add wave -divider pixels
add wave /tb_digit/in_valid /tb_digit/in_ready
add wave -radix unsigned /tb_digit/sent
add wave -divider "conv to pool"
add wave /tb_digit/dut/c_valid /tb_digit/dut/c_ready
add wave -radix unsigned /tb_digit/dut/c_data
add wave -divider "pool to dense"
add wave /tb_digit/dut/p_valid /tb_digit/dut/p_ready
add wave -radix unsigned /tb_digit/dut/p_data
add wave -divider "dense to argmax"
add wave /tb_digit/dut/s_valid
add wave -radix decimal /tb_digit/dut/s_data
add wave -divider result
add wave /tb_digit/out_valid
add wave -radix unsigned /tb_digit/result
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 110 -valuecolwidth 70
