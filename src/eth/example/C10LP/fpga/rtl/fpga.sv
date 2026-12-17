// SPDX-License-Identifier: MIT
/*

Copyright (c) 2014-2025 FPGA Ninja, LLC

Authors:
- Alex Forencich

*/

`resetall
`timescale 1ns / 1ps
`default_nettype none

/*
 * FPGA top-level module
 */
module fpga #
(
    // simulation (set to avoid vendor primitives)
    parameter logic SIM = 1'b0,
    // vendor ("GENERIC", "XILINX", "ALTERA")
    parameter string VENDOR = "ALTERA",
    // device family
    parameter string FAMILY = "Cyclone 10 LP",
    // Use 90 degree clock for RGMII transmit
    parameter logic USE_CLK90 = 1'b1
)
(
    /*
     * Clock: 50MHz
     * Reset: Push button, active low
     */
    input  wire logic        c10_clk50m,
    input  wire logic        c10_resetn,

    /*
     * GPIO
     */
    input  wire logic [3:0]  user_pb,
    input  wire logic [2:0]  user_dip,
    output wire logic [3:0]  user_led,

    /*
     * UART: 3 Mbaud, 8N1 (Arduino header D0/D1, external USB-UART adapter)
     */
    input  wire logic        uart_rxd,
    output wire logic        uart_txd,

    /*
     * Ethernet: 1000BASE-T RGMII (Intel PEF7071 PHY)
     */
    input  wire logic        enet_rx_clk,
    input  wire logic [3:0]  enet_rx_d,
    input  wire logic        enet_rx_dv,
    output wire logic        enet_tx_clk,
    output wire logic [3:0]  enet_tx_d,
    output wire logic        enet_tx_en,
    output wire logic        enet_resetn,
    input  wire logic        enet_int
);

// Clock and reset

// Internal 125 MHz clock
wire clk_int;
wire clk90_int;
wire rst_int;

wire pll_rst = ~c10_resetn;
wire pll_locked;

wire [4:0] pll_clk;

// PLL instance
altpll #(
    .intended_device_family("Cyclone 10 LP"),
    .lpm_type("altpll"),
    .operation_mode("NORMAL"),
    .pll_type("AUTO"),
    .compensate_clock("CLK0"),
    // 50 MHz input
    .inclk0_input_frequency(20000),
    // 50 MHz * 5 / 2 = 125 MHz, 0 degrees
    .clk0_multiply_by(5),
    .clk0_divide_by(2),
    .clk0_duty_cycle(50),
    .clk0_phase_shift("0"),
    // 50 MHz * 5 / 2 = 125 MHz, 90 degrees (2 ns)
    .clk1_multiply_by(5),
    .clk1_divide_by(2),
    .clk1_duty_cycle(50),
    .clk1_phase_shift("2000"),
    .port_clk0("PORT_USED"),
    .port_clk1("PORT_USED"),
    .port_clk2("PORT_UNUSED"),
    .port_clk3("PORT_UNUSED"),
    .port_clk4("PORT_UNUSED"),
    .port_areset("PORT_USED"),
    .port_locked("PORT_USED"),
    .port_inclk0("PORT_USED"),
    .port_inclk1("PORT_UNUSED"),
    .width_clock(5)
)
clk_pll_inst (
    .inclk({1'b0, c10_clk50m}),
    .areset(pll_rst),
    .clk(pll_clk),
    .locked(pll_locked)
);

assign clk_int = pll_clk[0];
assign clk90_int = pll_clk[1];

taxi_sync_reset #(
    .N(4)
)
sync_reset_inst (
    .clk(clk_int),
    .rst(~pll_locked),
    .out(rst_int)
);

// GPIO
wire [3:0] btn_int;
wire [2:0] sw_int;
wire [3:0] led_int;

taxi_debounce_switch #(
    .WIDTH(7),
    .N(4),
    .RATE(125000)
)
debounce_switch_inst (
    .clk(clk_int),
    .rst(rst_int),
    // push buttons are active low
    .in({~user_pb,
        user_dip}),
    .out({btn_int,
        sw_int})
);

// LEDs are active low
assign user_led = ~led_int;

wire uart_rxd_int;

taxi_sync_signal #(
    .WIDTH(1),
    .N(2)
)
sync_signal_inst (
    .clk(clk_int),
    .in({uart_rxd}),
    .out({uart_rxd_int})
);

fpga_core #(
    .SIM(SIM),
    .VENDOR(VENDOR),
    .FAMILY(FAMILY),
    .USE_CLK90(USE_CLK90)
)
core_inst (
    /*
     * Clock: 125MHz
     * Synchronous reset
     */
    .clk(clk_int),
    .clk90(clk90_int),
    .rst(rst_int),

    /*
     * GPIO
     */
    .btn(btn_int),
    .sw(sw_int),
    .led(led_int),

    /*
     * UART: 3 Mbaud, 8N1
     */
    .uart_rxd(uart_rxd_int),
    .uart_txd(uart_txd),

    /*
     * Ethernet: 1000BASE-T RGMII
     */
    .phy_rgmii_rx_clk(enet_rx_clk),
    .phy_rgmii_rxd(enet_rx_d),
    .phy_rgmii_rx_ctl(enet_rx_dv),
    .phy_rgmii_tx_clk(enet_tx_clk),
    .phy_rgmii_txd(enet_tx_d),
    .phy_rgmii_tx_ctl(enet_tx_en),
    .phy_reset_n(enet_resetn),
    .phy_int_n(enet_int)
);

endmodule

`resetall
