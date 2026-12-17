# Taxi Example Design for Cyclone 10 LP Evaluation Kit

## Introduction

This example design targets the Intel Cyclone 10 LP FPGA Evaluation Kit.

The design places a looped-back MAC on the BASE-T port, as well as XFCP on a UART for monitoring and control.  It is a port of the Arty A7 example design, with the MII MAC replaced by an RGMII MAC.

*  UART on the Arduino header (D0 = RXD, D1 = TXD, 3.3 V; needs an external USB-UART adapter, the board has no UART to the host)
    *  XFCP (3 Mbaud)
*  RJ-45 Ethernet port with Intel PEF7071 PHY
    *  Looped-back 10M/100M/1G MAC via RGMII

## Board details

*  FPGA: 10CL025YU256I7G
*  PHY: Intel XWAY PHY11G PEF7071 via RGMII
*  Board revision A2 or later (Rev A1 does not support Ethernet)

## GPIO

*  LED0-LED1 (D6, D7): link speed detected from the PHY receive clock (00 = 10M, 01 = 100M, 10 = 1G)
*  LED2-LED3 (D8, D9): push buttons PB2-PB3 XOR DIP switches SW1.1-SW1.2
*  Push button S2: reset

## Licensing

*  Toolchain
    *  Quartus Prime Standard (tested with 25.1; Lite not tested)
    *  sv-polyfill (https://github.com/JakaBac/sv_polyfill, MIT)
*  IP
    *  No licensed vendor IP or 3rd party IP (uses the altpll and altddio megafunctions directly)

## Notes

*  Cyclone 10 LP is not supported by Quartus Prime Pro, and Quartus Prime Standard cannot read the SystemVerilog in this repository as written.  The build therefore passes all sources through sv-polyfill first, which rewrites only the constructs Quartus Standard rejects (bare generate blocks, inline genvars, elaboration-time `$fatal`, parameters read through interface ports, port defaults, casts after unary operators) and copies everything else unchanged.  The rewritten sources are written to `fpga/polyfill`, together with `polyfill-report.txt` listing every change.
*  The statistics name strings (`STAT_STR_EN`) are disabled: the 1024x128 strings RAM does not fit next to the 16 KB MAC FIFOs (66 M9K blocks in the 10CL025).  The statistics counters are still available over XFCP.
*  Receive timing assumes the PHY adds the RGMII receive clock delay (RGMII-ID); transmit data is center-aligned by forwarding TXC from a 90 degree PLL output, so the PHY must not add a transmit clock delay.  Check the PEF7071 configuration on the board if frames are not received or transmitted correctly at 1 Gbps.

## How to build

The build needs sv-polyfill (https://github.com/JakaBac/sv_polyfill), a Python tool (Python 3.10 or newer) that pulls in the slang SystemVerilog parser (pyslang).  Install it in a virtual environment:

```
python3 -m venv ~/venv-sv-polyfill
~/venv-sv-polyfill/bin/pip install git+https://github.com/JakaBac/sv_polyfill
```

Run `make` in the `fpga` subdirectory to build the bitstream.  Ensure that the Quartus Prime Standard toolchain components and `sv-polyfill` are in PATH (e.g. `export PATH=~/venv-sv-polyfill/bin:$PATH`), or pass `POLYFILL=~/venv-sv-polyfill/bin/sv-polyfill` to `make`.

## How to test

Run `make program` to program the board over JTAG (USB Blaster II on the board), or `make flash` to write the EPCQ-A configuration flash.

To test the looped-back MAC, it is recommended to use a network tester like the Viavi T-BERD 5800 that supports basic layer 2 tests with a loopback.  Do not connect the looped-back MAC to a network as the reflected packets may cause problems.
