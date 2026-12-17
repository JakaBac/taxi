# SPDX-License-Identifier: MIT
#
# Timing constraints for the Intel MAX 10 FPGA Development Kit
# part: 10M50DAF484I6G

# 50 MHz clock
create_clock -period 20.000 -name clk_50_max10 [get_ports clk_50_max10]

derive_pll_clocks
derive_clock_uncertainty

# PLL outputs: 125 MHz, 0 degrees (clk_pll_inst|auto_generated|pll1|clk[0]) and
# 90 degrees (clk_pll_inst|auto_generated|pll1|clk[1])

# reset button
set_false_path -from [get_ports {fpga_resetn}]
set_input_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {fpga_resetn}]

# GPIO
set_false_path -from [get_ports {user_pb[*] user_dipsw[*]}]
set_input_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {user_pb[*] user_dipsw[*]}]
set_false_path -to [get_ports {user_led[*]}]
set_output_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {user_led[*]}]

# UART
set_false_path -from [get_ports {uart_rx}]
set_input_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {uart_rx}]
set_false_path -to [get_ports {uart_tx}]
set_output_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {uart_tx}]
