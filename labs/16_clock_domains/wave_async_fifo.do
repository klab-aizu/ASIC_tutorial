add wave -divider "write side"
add wave /tb_async_fifo/wclk /tb_async_fifo/in_valid /tb_async_fifo/in_ready
add wave -radix unsigned /tb_async_fifo/in_data
add wave /tb_async_fifo/dut/wgray
add wave -divider "read side"
add wave /tb_async_fifo/rclk /tb_async_fifo/dut/wgray_r /tb_async_fifo/dut/rgray
add wave /tb_async_fifo/out_valid /tb_async_fifo/out_ready
add wave -radix unsigned /tb_async_fifo/out_data
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 110 -valuecolwidth 70
