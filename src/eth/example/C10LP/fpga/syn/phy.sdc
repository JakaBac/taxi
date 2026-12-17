# SPDX-License-Identifier: MIT
#
# Timing constraints for the RGMII PHY (Intel PEF7071) on the
# Intel Cyclone 10 LP FPGA Evaluation Kit
#
# Receive: the PHY is expected to delay RXC by ~2 ns (RGMII-ID), so data
# arrives center-aligned to RXC and is captured directly with RXC.
# Transmit: TXD/TX_CTL are launched by the 0 degree 125 MHz clock and TXC
# is forwarded from the 90 degree clock, so data is center-aligned at the
# PHY (no TX delay needed in the PHY).

# RX clock, 125 MHz (1000BASE-T); 90 degrees after the launching edge
create_clock -period 8.000 -name enet_rx_clk_virt
create_clock -period 8.000 -waveform {2.000 6.000} -name enet_rx_clk [get_ports enet_rx_clk]

# data valid window: +/- 0.5 ns around the launching edge of the virtual clock
set_input_delay -clock enet_rx_clk_virt -max  0.5 [get_ports {enet_rx_d[*] enet_rx_dv}]
set_input_delay -clock enet_rx_clk_virt -min -0.5 [get_ports {enet_rx_d[*] enet_rx_dv}]
set_input_delay -clock enet_rx_clk_virt -clock_fall -max  0.5 [get_ports {enet_rx_d[*] enet_rx_dv}] -add_delay
set_input_delay -clock enet_rx_clk_virt -clock_fall -min -0.5 [get_ports {enet_rx_d[*] enet_rx_dv}] -add_delay

# center-aligned DDR capture: rising edge captures rising launch, falling captures falling
set_false_path -setup -rise_from [get_clocks enet_rx_clk_virt] -fall_to [get_clocks enet_rx_clk]
set_false_path -setup -fall_from [get_clocks enet_rx_clk_virt] -rise_to [get_clocks enet_rx_clk]
set_false_path -hold  -rise_from [get_clocks enet_rx_clk_virt] -rise_to [get_clocks enet_rx_clk]
set_false_path -hold  -fall_from [get_clocks enet_rx_clk_virt] -fall_to [get_clocks enet_rx_clk]

# TX clock forwarded from the 90 degree PLL output through the DDR output register
create_generated_clock -name enet_tx_clk -source [get_pins {clk_pll_inst|auto_generated|pll1|clk[1]}] [get_ports enet_tx_clk]

# PHY input setup 1.0 ns, hold 0.8 ns (RGMII v2.0, no TX delay in the PHY)
set_output_delay -clock enet_tx_clk -max  1.0 [get_ports {enet_tx_d[*] enet_tx_en}]
set_output_delay -clock enet_tx_clk -min -0.8 [get_ports {enet_tx_d[*] enet_tx_en}]
set_output_delay -clock enet_tx_clk -clock_fall -max  1.0 [get_ports {enet_tx_d[*] enet_tx_en}] -add_delay
set_output_delay -clock enet_tx_clk -clock_fall -min -0.8 [get_ports {enet_tx_d[*] enet_tx_en}] -add_delay

# DDR output: rising launch -> rising TXC, falling launch -> falling TXC
set_false_path -setup -rise_from [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] -fall_to [get_clocks enet_tx_clk]
set_false_path -setup -fall_from [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] -rise_to [get_clocks enet_tx_clk]
set_false_path -hold  -rise_from [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] -fall_to [get_clocks enet_tx_clk]
set_false_path -hold  -fall_from [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] -rise_to [get_clocks enet_tx_clk]

# the forwarded clock itself is not a data output
set_false_path -to [get_ports {enet_tx_clk}]

# RX and TX clock domains are asynchronous; crossings use the taxi
# synchronizers and asynchronous FIFOs (gray-code pointers)
set_clock_groups -asynchronous \
    -group [get_clocks {enet_rx_clk enet_rx_clk_virt}] \
    -group [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0] clk_pll_inst|auto_generated|pll1|clk[1] enet_tx_clk}]

# PHY reset and interrupt
set_false_path -to [get_ports {enet_resetn}]
set_output_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {enet_resetn}]
set_false_path -from [get_ports {enet_int}]
set_input_delay -clock [get_clocks {clk_pll_inst|auto_generated|pll1|clk[0]}] 0 [get_ports {enet_int}]
