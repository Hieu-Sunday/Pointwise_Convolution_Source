# Chu ky phai trung voi CLK_PERIOD trong testbench
create_clock -name core_clk -period 4.000 [get_ports {Clk}]

# Chan vao da qua mach dong bo sync_n, chan ra chi doc khi da on dinh
set_false_path -from [get_ports {Reset Start ReadAllow ROEn CaseSelect[*] ROAddr[*]}]
set_false_path -to [get_ports {Done LoadDone Data_out[*]}]
