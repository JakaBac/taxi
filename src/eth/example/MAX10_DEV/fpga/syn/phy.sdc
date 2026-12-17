# SPDX-License-Identifier: MIT
#
# Timing constraints for the RGMII PHY A (Marvell 88E1111) on the
# Intel MAX 10 FPGA Development Kit
#
# The PHY is used with its default RGMII timing (no internal clock delays).
# Receive: RXC is edge-aligned with RXD/RX_CTL at the FPGA pins; data is
# captured directly with RXC, the required delay comes from the FPGA clock
# path (and input delay chains chosen by the fitter).
# Transmit: TXD/TX_CTL are launched by the 0 degree 125 MHz clock and TXC
# is forwarded from the 90 degree clock, so data is center-aligned at the
# PHY.

set clk_int [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}]

# RX clock, 125 MHz (1000BASE-T), edge-aligned with the data
create_clock -period 8.000 -name eneta_rx_clk_virt
create_clock -period 8.000 -name eneta_rx_clk [get_ports eneta_rx_clk]

# RGMII v2.0 TskewT: data changes within +/- 0.5 ns of the clock edges
set_input_delay -clock eneta_rx_clk_virt -max  0.5 [get_ports {eneta_rx_d[*] eneta_rx_dv}]
set_input_delay -clock eneta_rx_clk_virt -min -0.5 [get_ports {eneta_rx_d[*] eneta_rx_dv}]
set_input_delay -clock eneta_rx_clk_virt -clock_fall -max  0.5 [get_ports {eneta_rx_d[*] eneta_rx_dv}] -add_delay
set_input_delay -clock eneta_rx_clk_virt -clock_fall -min -0.5 [get_ports {eneta_rx_d[*] eneta_rx_dv}] -add_delay

# edge-aligned DDR capture: each edge captures the data launched by the same
# edge (setup), and must not see the data launched by the following opposite
# edge (hold, default opposite-edge relationship)
set_multicycle_path -setup -end -rise_from [get_clocks eneta_rx_clk_virt] -rise_to [get_clocks eneta_rx_clk] 0
set_multicycle_path -setup -end -fall_from [get_clocks eneta_rx_clk_virt] -fall_to [get_clocks eneta_rx_clk] 0
set_false_path -setup -rise_from [get_clocks eneta_rx_clk_virt] -fall_to [get_clocks eneta_rx_clk]
set_false_path -setup -fall_from [get_clocks eneta_rx_clk_virt] -rise_to [get_clocks eneta_rx_clk]
set_false_path -hold  -rise_from [get_clocks eneta_rx_clk_virt] -rise_to [get_clocks eneta_rx_clk]
set_false_path -hold  -fall_from [get_clocks eneta_rx_clk_virt] -fall_to [get_clocks eneta_rx_clk]

# TX clock forwarded from the 90 degree PLL output through the DDR output register
create_generated_clock -name eneta_gtx_clk -source [get_pins {clk_pll_inst|auto_generated|pll1|clk[1]}] [get_ports eneta_gtx_clk]

# PHY input setup 1.0 ns, hold 0.8 ns (RGMII v2.0, no TX delay in the PHY)
set_output_delay -clock eneta_gtx_clk -max  1.0 [get_ports {eneta_tx_d[*] eneta_tx_en}]
set_output_delay -clock eneta_gtx_clk -min -0.8 [get_ports {eneta_tx_d[*] eneta_tx_en}]
set_output_delay -clock eneta_gtx_clk -clock_fall -max  1.0 [get_ports {eneta_tx_d[*] eneta_tx_en}] -add_delay
set_output_delay -clock eneta_gtx_clk -clock_fall -min -0.8 [get_ports {eneta_tx_d[*] eneta_tx_en}] -add_delay

# DDR output: rising launch -> rising TXC, falling launch -> falling TXC
set_false_path -setup -rise_from $clk_int -fall_to [get_clocks eneta_gtx_clk]
set_false_path -setup -fall_from $clk_int -rise_to [get_clocks eneta_gtx_clk]
set_false_path -hold  -rise_from $clk_int -fall_to [get_clocks eneta_gtx_clk]
set_false_path -hold  -fall_from $clk_int -rise_to [get_clocks eneta_gtx_clk]

# the forwarded clock itself is not a data output
set_false_path -to [get_ports {eneta_gtx_clk}]

# RX and TX clock domains are asynchronous; crossings use the taxi
# synchronizers and asynchronous FIFOs (gray-code pointers)
set_clock_groups -asynchronous \
    -group [get_clocks {eneta_rx_clk eneta_rx_clk_virt}] \
    -group [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0] clk_pll_inst|auto_generated|pll1|clk[1] eneta_gtx_clk}]

# PHY reset, interrupt and unused MII transmit error
set_false_path -to [get_ports {eneta_resetn eneta_tx_er}]
set_output_delay -clock $clk_int 0 [get_ports {eneta_resetn eneta_tx_er}]
set_false_path -from [get_ports {eneta_intn}]
set_input_delay -clock $clk_int 0 [get_ports {eneta_intn}]
