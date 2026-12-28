set_property -dict {PACKAGE_PIN Y9 IOSTANDARD LVCMOS33} [get_ports Clk]
set_clock_groups -asynchronous -group [get_clocks clk_out1_clk_wiz_0] -group [get_clocks clk_out2_clk_wiz_0]