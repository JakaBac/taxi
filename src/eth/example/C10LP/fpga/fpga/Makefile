# SPDX-License-Identifier: MIT
#
# Copyright (c) 2025 FPGA Ninja, LLC
#
# Authors:
# - Alex Forencich
#

# FPGA settings
FPGA_TOP = fpga
FPGA_FAMILY = "Cyclone 10 LP"
FPGA_DEVICE = 10CL025YU256I7G

RTL_DIR = ../rtl
LIB_DIR = ../lib
TAXI_SRC_DIR = $(LIB_DIR)/taxi/src

# Files for synthesis
SYN_FILES = $(RTL_DIR)/fpga.sv
SYN_FILES += $(RTL_DIR)/fpga_core.sv
SYN_FILES += $(TAXI_SRC_DIR)/eth/rtl/taxi_eth_mac_1g_rgmii_fifo.f
SYN_FILES += $(TAXI_SRC_DIR)/xfcp/rtl/taxi_xfcp_if_uart.f
SYN_FILES += $(TAXI_SRC_DIR)/xfcp/rtl/taxi_xfcp_switch.sv
SYN_FILES += $(TAXI_SRC_DIR)/xfcp/rtl/taxi_xfcp_mod_stats.f
SYN_FILES += $(TAXI_SRC_DIR)/sync/rtl/taxi_sync_reset.sv
SYN_FILES += $(TAXI_SRC_DIR)/sync/rtl/taxi_sync_signal.sv
SYN_FILES += $(TAXI_SRC_DIR)/io/rtl/taxi_debounce_switch.sv

# Settings files (pins, I/O standards, device options)
QSF_FILES = ../syn/fpga.qsf

# Timing constraints
SDC_FILES = ../syn/fpga.sdc
SDC_FILES += ../syn/phy.sdc

include ../common/quartus.mk

program: $(FPGA_TOP).sof
	quartus_pgm --no_banner --mode=jtag -o "P;$(FPGA_TOP).sof"

$(FPGA_TOP).jic: $(FPGA_TOP).sof
	quartus_cpf -c -d EPCQ128A -s $(FPGA_DEVICE) $(FPGA_TOP).sof $(FPGA_TOP).jic

flash: $(FPGA_TOP).jic
	quartus_pgm --no_banner --mode=jtag -o "IPV;$(FPGA_TOP).jic"
