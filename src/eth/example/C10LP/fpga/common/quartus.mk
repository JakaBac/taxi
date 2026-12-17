# SPDX-License-Identifier: MIT
###################################################################
#
# Intel Quartus Prime Standard Makefile
#
# SystemVerilog sources are passed through sv-polyfill first, which
# rewrites only the constructs Quartus Prime Standard rejects and
# copies everything else unchanged.  Quartus then reads the files
# from the polyfill output directory.
#
###################################################################
#
# Parameters:
# FPGA_TOP - Top module name
# FPGA_FAMILY - FPGA family (e.g. "Cyclone 10 LP")
# FPGA_DEVICE - FPGA device (e.g. 10CL025YU256I7G)
# SYN_FILES - list of source files (.sv, .v, or .f file lists)
# QSF_FILES - list of settings files (pins, I/O standards, options)
# SDC_FILES - list of timing constraint files
# POLYFILL - sv-polyfill command (default: sv-polyfill)
# POLYFILL_TARGET - sv-polyfill target (default: quartus-std-25.1)
# POLYFILL_ARGS - extra sv-polyfill arguments
#
# Note: SYN_FILES supports file list files.  File list files are files
# with a .f extension that contain a list of additional files to
# include, one path relative to the .f file location per line.  The .f
# files are processed recursively, and then the complete file list is
# de-duplicated, with later files in the list taking precedence.
#
# Example:
#
# FPGA_TOP = fpga
# FPGA_FAMILY = "Cyclone 10 LP"
# FPGA_DEVICE = 10CL025YU256I7G
# SYN_FILES = ../rtl/fpga.sv
# QSF_FILES = ../syn/fpga.qsf
# SDC_FILES = ../syn/fpga.sdc
# include ../common/quartus.mk
#
###################################################################

# phony targets
.PHONY: fpga quartus polyfill tmpclean clean distclean

# output files to hang on to
.PRECIOUS: %.sof %.map.rpt %.fit.rpt %.asm.rpt %.sta.rpt
.SECONDARY:

CONFIG ?= config.mk
-include $(CONFIG)

FPGA_TOP ?= fpga
PROJECT ?= $(FPGA_TOP)

POLYFILL ?= sv-polyfill
POLYFILL_TARGET ?= quartus-std-25.1
POLYFILL_DIR = polyfill

# handle file list files
process_f_file = $(call process_f_files,$(addprefix $(dir $1),$(shell cat $1)))
process_f_files = $(foreach f,$1,$(if $(filter %.f,$f),$(call process_f_file,$f),$f))
uniq_base = $(if $1,$(call uniq_base,$(foreach f,$1,$(if $(filter-out $(notdir $(lastword $1)),$(notdir $f)),$f,))) $(lastword $1))
SYN_FILES := $(call uniq_base,$(call process_f_files,$(SYN_FILES)))

ASSIGNMENT_FILES = $(PROJECT).qpf $(PROJECT).qsf

###################################################################
# Main Targets
#
# all: build everything (fpga)
# fpga: build FPGA config
# polyfill: only run sv-polyfill on the sources
# quartus: open project in Quartus
# program: program the FPGA over JTAG
# tmpclean: remove intermediate files
# clean: remove output files and project files
# distclean: remove archived output files
###################################################################

all: fpga

fpga: $(PROJECT).sof

polyfill: $(POLYFILL_DIR)/files.f

quartus: $(PROJECT).qpf
	quartus $(PROJECT).qpf

tmpclean::
	-rm -rf *.rpt *.summary *.done *.smsg *.chg smart.log *.htm *.eqn *.pin *.qsf *.qpf *.sld *.txt *.qws *.stp
	-rm -rf db incremental_db greybox_tmp polyfill

clean:: tmpclean
	-rm -rf *.sof *.pof *.jdi *.jic *.map

distclean:: clean
	-rm -rf rev

map: smart.log $(PROJECT).map.rpt
fit: smart.log $(PROJECT).fit.rpt
asm: smart.log $(PROJECT).asm.rpt
sta: smart.log $(PROJECT).sta.rpt
smart: smart.log

###################################################################
# Executable Configuration
###################################################################

MAP_ARGS = --read_settings_files=on --write_settings_files=off
FIT_ARGS = --read_settings_files=on --write_settings_files=off
ASM_ARGS = --read_settings_files=on --write_settings_files=off
STA_ARGS =

###################################################################
# Target implementations
###################################################################

STAMP = echo done >

# SystemVerilog polyfill: one run over the whole design (some rules
# change a module and all of its instantiations together)
$(POLYFILL_DIR)/files.f: $(SYN_FILES) Makefile
	rm -rf $(POLYFILL_DIR)
	$(POLYFILL) --target $(POLYFILL_TARGET) $(POLYFILL_ARGS) -o $(POLYFILL_DIR) $(SYN_FILES)

%.map.rpt: map.chg $(POLYFILL_DIR)/files.f
	quartus_map $(MAP_ARGS) $(PROJECT)

%.fit.rpt: fit.chg %.map.rpt $(SDC_FILES)
	quartus_fit $(FIT_ARGS) $(PROJECT)

%.sta.rpt: sta.chg %.fit.rpt
	quartus_sta $(STA_ARGS) $(PROJECT)

%.asm.rpt: asm.chg %.sta.rpt
	quartus_asm $(ASM_ARGS) $(PROJECT)
	mkdir -p rev
	EXT=sof; COUNT=100; \
	while [ -e rev/$*_rev$$COUNT.$$EXT ]; \
	do COUNT=$$((COUNT+1)); done; \
	cp $*.$$EXT rev/$*_rev$$COUNT.$$EXT; \
	echo "Output: rev/$*_rev$$COUNT.$$EXT";

%.sof: smart.log %.asm.rpt ;


smart.log: $(ASSIGNMENT_FILES)
	quartus_sh --determine_smart_action $(PROJECT) > smart.log

###################################################################
# Project initialization
###################################################################

$(ASSIGNMENT_FILES): $(POLYFILL_DIR)/files.f $(QSF_FILES) $(SDC_FILES) Makefile
	rm -f $(PROJECT).qsf
	quartus_sh --prepare -f $(FPGA_FAMILY) -d $(FPGA_DEVICE) -t $(FPGA_TOP) $(PROJECT)
	echo >> $(PROJECT).qsf
	echo "# Source files (sv-polyfill output, target $(POLYFILL_TARGET))" >> $(PROJECT).qsf
	for x in $$(cat $(POLYFILL_DIR)/files.f); do \
		case $${x##*.} in \
			sv|SV) echo set_global_assignment -name SYSTEMVERILOG_FILE $$x >> $(PROJECT).qsf ;;\
			v|V) echo set_global_assignment -name VERILOG_FILE $$x >> $(PROJECT).qsf ;;\
			vhd|VHD) echo set_global_assignment -name VHDL_FILE $$x >> $(PROJECT).qsf ;;\
			*) echo set_global_assignment -name SOURCE_FILE $$x >> $(PROJECT).qsf ;;\
		esac; \
	done
	echo >> $(PROJECT).qsf
	echo "# SDC files" >> $(PROJECT).qsf
	for x in $(SDC_FILES); do echo set_global_assignment -name SDC_FILE $$x >> $(PROJECT).qsf; done
	for x in $(QSF_FILES); do printf "\n#\n# Included QSF file $$x\n#\n" >> $(PROJECT).qsf; cat $$x >> $(PROJECT).qsf; done

map.chg:
	$(STAMP) map.chg
fit.chg:
	$(STAMP) fit.chg
sta.chg:
	$(STAMP) sta.chg
asm.chg:
	$(STAMP) asm.chg
