# Taxi Example Design for MAX 10 FPGA Development Kit

## Introduction

This example design targets the Intel MAX 10 FPGA Development Kit.

The design places a looped-back MAC on the BASE-T port A, as well as XFCP on the USB UART for monitoring and control.  It is a port of the Arty A7 example design, with the MII MAC replaced by an RGMII MAC.

*  USB UART (FT232R, mini-USB J11)
    *  XFCP (3 Mbaud)
*  RJ-45 Ethernet port A (bottom) with Marvell 88E1111 PHY
    *  Looped-back 10M/100M/1G MAC via RGMII

## Board details

*  FPGA: 10M50DAF484I6G
*  USB UART: FTDI FT232R
*  PHY: Marvell 88E1111 via RGMII (port A; port B is not used)

## GPIO

*  LED0-LED1 (D15, D16): link speed detected from the PHY receive clock (00 = 10M, 01 = 100M, 10 = 1G)
*  LED2-LED4 (D17-D19): push buttons PB0-PB2 XOR DIP switches SW1.1-SW1.3
*  Push button S6 (CPU reset): reset

## Licensing

*  Toolchain
    *  Quartus Prime Standard (tested with 25.1; Lite not tested)
    *  sv-polyfill (https://github.com/JakaBac/sv_polyfill, MIT)
*  IP
    *  No licensed vendor IP or 3rd party IP (uses the altpll and altddio megafunctions directly)

## Notes

*  Quartus Prime Standard cannot read the SystemVerilog in this repository as written.  The build therefore passes all sources through sv-polyfill first, which rewrites only the constructs Quartus Standard rejects (bare generate blocks, inline genvars, elaboration-time `$fatal`, parameters read through interface ports, port defaults, casts after unary operators) and copies everything else unchanged.  The rewritten sources are written to `fpga/polyfill`, together with `polyfill-report.txt` listing every change.
*  The statistics name strings (`STAT_STR_EN`) are disabled: Quartus Standard does not infer the byte-enable strings RAM as block RAM, and built from registers it does not fit.  The statistics counters are still available over XFCP.
*  The 50 MHz clock comes from the board's programmable oscillator (U2); the design assumes its default frequency.
*  The PHY is used with its default RGMII timing, i.e. without internal clock delays (no MDIO configuration is done).  Receive data is edge-aligned with RXC and captured directly; the timing constraints make the fitter place the capture registers so that the clock path provides the delay.  Transmit data is center-aligned by forwarding TXC from a 90 degree PLL output.  If the PHY has been configured to add RGMII delays (register 20), 1 Gbps operation will not work with these settings.
*  The design uses initialized RAMs, so the internal configuration mode is set to "single image with RAM initialization".

## How to build

The build needs sv-polyfill (https://github.com/JakaBac/sv_polyfill), a Python tool (Python 3.10 or newer) that pulls in the slang SystemVerilog parser (pyslang).  Install it in a virtual environment:

```
python3 -m venv ~/venv-sv-polyfill
~/venv-sv-polyfill/bin/pip install git+https://github.com/JakaBac/sv_polyfill
```

Run `make` in the `fpga` subdirectory to build the bitstream.  Ensure that the Quartus Prime Standard toolchain components and `sv-polyfill` are in PATH (e.g. `export PATH=~/venv-sv-polyfill/bin:$PATH`), or pass `POLYFILL=~/venv-sv-polyfill/bin/sv-polyfill` to `make`.

## How to test

Run `make program` to program the FPGA over JTAG (on-board Intel FPGA Download Cable II), or `make flash` to write the design to the MAX 10 internal configuration flash.

To test the looped-back MAC, it is recommended to use a network tester like the Viavi T-BERD 5800 that supports basic layer 2 tests with a loopback.  Do not connect the looped-back MAC to a network as the reflected packets may cause problems.
