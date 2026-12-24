add wave /tb_reader/clk
add wave -label D {/tb_reader/dut/\core_conv_sum_reg[11] /D}
add wave -label Q {/tb_reader/dut/\core_conv_sum_reg[11] /Q}
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 110 -valuecolwidth 70
