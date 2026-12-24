add wave /tb_fifo/clk
add wave -divider input
add wave /tb_fifo/in_valid /tb_fifo/in_ready
add wave -radix unsigned /tb_fifo/in_data
add wave -divider inside
add wave -radix unsigned /tb_fifo/dut/wr /tb_fifo/dut/rd /tb_fifo/dut/mem
add wave -divider output
add wave /tb_fifo/out_valid /tb_fifo/out_ready
add wave -radix unsigned /tb_fifo/out_data
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 110 -valuecolwidth 70
