add wave /tb_stage/clk
foreach {l t} {a stage c deaf} {
  add wave -divider "$t, input"
  add wave /tb_stage/$l/in_valid /tb_stage/$l/in_ready
  add wave -radix unsigned /tb_stage/$l/in_data
  add wave -divider "$t, output"
  add wave /tb_stage/$l/out_valid /tb_stage/$l/out_ready
  add wave -radix unsigned /tb_stage/$l/out_data /tb_stage/$l/wrong
}
configure wave -signalnamewidth 1 -timelineunits ns -namecolwidth 110 -valuecolwidth 70
