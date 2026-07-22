# bf_fpga_host.xdc — Artix-7 host top
# 100 MHz system clock (period 10 ns). Change if board clock differs.
create_clock -period 10.000 -name clk -waveform {0.000 5.000} [get_ports clk]
set_false_path -from [get_ports rst_n]
# Host bus is slow vs clk; don't over-constrain async-ish software strobes
set_false_path -from [get_ports we]
set_false_path -from [get_ports re]
