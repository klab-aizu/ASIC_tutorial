add wave -divider "UART pins"
add wave tb_uart_sram/clk tb_uart_sram/rst_n tb_uart_sram/rxd tb_uart_sram/txd
add wave -divider "Controller"
add wave -radix unsigned tb_uart_sram/dut/u_ctrl/state
add wave -radix hexadecimal tb_uart_sram/dut/rx_data tb_uart_sram/dut/rx_valid tb_uart_sram/dut/tx_data tb_uart_sram/dut/tx_start
add wave -divider "SRAM port 0"
add wave tb_uart_sram/dut/ram_csb tb_uart_sram/dut/ram_web
add wave -radix hexadecimal tb_uart_sram/dut/ram_addr tb_uart_sram/dut/ram_din tb_uart_sram/dut/ram_dout
configure wave -signalnamewidth 1 -timelineunits us
run -all
view wave
wave zoom range 0ns 1160us
