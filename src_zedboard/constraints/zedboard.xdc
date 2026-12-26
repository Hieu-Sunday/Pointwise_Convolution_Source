create_clock -name core_clk -period 10.000 [get_ports Clk]
set_property -dict {PACKAGE_PIN Y9 IOSTANDARD LVCMOS33} [get_ports Clk]