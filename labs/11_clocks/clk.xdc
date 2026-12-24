# Two clocks that have nothing to do with each other
create_clock -name clk_a -period 10.000 [get_ports clk_a]
create_clock -name clk_b -period 7.000 [get_ports clk_b]
