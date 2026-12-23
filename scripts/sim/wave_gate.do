add wave tb_uart_sram/clk tb_uart_sram/rst_n tb_uart_sram/rxd tb_uart_sram/txd
add wave -divider "RAM"
add wave tb_uart_sram/dut/u_ram/clk0 tb_uart_sram/dut/ram_csb
add wave -radix hexadecimal tb_uart_sram/dut/ram_addr tb_uart_sram/dut/ram_din tb_uart_sram/dut/ram_dout
add wave -divider "Receiver"
add wave -label s1_CLK tb_uart_sram/dut/u_rx/s1_reg/CLK
add wave -label s1_Q tb_uart_sram/dut/u_rx/s1_reg/Q
add wave -label s2_CLK tb_uart_sram/dut/u_rx/s2_reg/CLK
add wave -label s2_Q tb_uart_sram/dut/u_rx/s2_reg/Q
configure wave -signalnamewidth 1 -timelineunits ns
run 1160 us
view wave
wave zoom full
