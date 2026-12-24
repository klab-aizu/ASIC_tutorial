# Signals around the clock gate of the RAM, zoomed in on the first read. See scripts/low_power/run.sh
add wave -label clk /tb_uart_sram/dut/clk
add wave -label ram_csb /tb_uart_sram/dut/u_ram/csb0
add wave -label ram_web /tb_uart_sram/dut/u_ram/web0
add wave -label gate /tb_uart_sram/dut/u_ram_cg/GATE
add wave -label ram_clk /tb_uart_sram/dut/u_ram/clk0
add wave -label addr -radix hex /tb_uart_sram/dut/u_ram/addr0
add wave -label dout -radix hex /tb_uart_sram/dut/u_ram/dout0
run 1160 us
wave zoom range 777080ns 777280ns
view wave
