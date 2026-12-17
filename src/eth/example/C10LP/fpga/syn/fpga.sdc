# SPDX-License-Identifier: MIT
#
# Timing constraints for the Intel Cyclone 10 LP FPGA Evaluation Kit
# part: 10CL025YU256I7G

# 50 MHz clock
create_clock -period 20.000 -name c10_clk50m [get_ports c10_clk50m]

derive_pll_clocks
derive_clock_uncertainty

# PLL outputs: 125 MHz, 0 degrees (clk_pll_inst|auto_generated|pll1|clk[0]) and
# 90 degrees (clk_pll_inst|auto_generated|pll1|clk[1])

# reset button
set_false_path -from [get_ports {c10_resetn}]
set_input_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {c10_resetn}]

# GPIO
set_false_path -from [get_ports {user_pb[*] user_dip[*]}]
set_input_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {user_pb[*] user_dip[*]}]
set_false_path -to [get_ports {user_led[*]}]
set_output_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {user_led[*]}]

# UART
set_false_path -from [get_ports {uart_rxd}]
set_input_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {uart_rxd}]
set_false_path -to [get_ports {uart_txd}]
set_output_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {uart_txd}]
