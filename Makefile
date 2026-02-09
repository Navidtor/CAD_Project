# Butterfly Escape - CAD Project Makefile
# University of Guilan
# Supports GHDL for simulation

# GHDL settings
# Use --std=93 for ISE 14.7 compatibility (default)
# Use --std=08 for VHDL-2008 features (not ISE compatible)
GHDL = ghdl
VHDL_STD ?= 93
GHDL_FLAGS = --std=$(VHDL_STD) -fsynopsys -frelaxed-rules --work=work

# Directories
SRC_DIR = src
TB_DIR = testbench
WORK_DIR = work

# Source files in compilation order
PKG_SRCS = \
	$(SRC_DIR)/core/butterfly_escape_pkg.vhd

UTIL_SRCS = \
	$(SRC_DIR)/utils/clock_divider.vhd \
	$(SRC_DIR)/utils/lfsr_random.vhd

INPUT_SRCS = \
	$(SRC_DIR)/input/button_debouncer.vhd \
	$(SRC_DIR)/input/input_controller.vhd

GRAPHICS_SRCS = \
	$(SRC_DIR)/graphics/vga_controller.vhd \
	$(SRC_DIR)/graphics/pixel_renderer.vhd

GAME_SRCS = \
	$(SRC_DIR)/game/path_generator.vhd \
	$(SRC_DIR)/game/ball_chain.vhd \
	$(SRC_DIR)/game/shooter.vhd \
	$(SRC_DIR)/game/collision_detector.vhd \
	$(SRC_DIR)/game/match_remover.vhd \
	$(SRC_DIR)/game/game_controller.vhd

TOP_SRCS = \
	$(SRC_DIR)/core/butterfly_escape_top.vhd

TB_SRCS = \
	$(TB_DIR)/tb_butterfly_escape.vhd \
	$(TB_DIR)/tb_butterfly_escape_extended.vhd

ALL_SRCS = $(PKG_SRCS) $(UTIL_SRCS) $(INPUT_SRCS) $(GRAPHICS_SRCS) $(GAME_SRCS) $(TOP_SRCS)

# Targets
.PHONY: all analyze elaborate simulate clean help check

all: analyze

# Create work directory
$(WORK_DIR):
	mkdir -p $(WORK_DIR)

# Analyze (compile) all source files
analyze: $(WORK_DIR)
	@echo "=== Analyzing VHDL sources ==="
	@for src in $(ALL_SRCS); do \
		echo "Analyzing $$src..."; \
		$(GHDL) -a $(GHDL_FLAGS) --workdir=$(WORK_DIR) $$src || exit 1; \
	done
	@echo "=== All sources analyzed successfully ==="

# Analyze testbench
analyze-tb: analyze
	@echo "=== Analyzing testbench ==="
	@for src in $(TB_SRCS); do \
		echo "Analyzing $$src..."; \
		$(GHDL) -a $(GHDL_FLAGS) --workdir=$(WORK_DIR) $$src || exit 1; \
	done

# Elaborate top-level entity
elaborate: analyze
	@echo "=== Elaborating butterfly_escape_top ==="
	$(GHDL) -e $(GHDL_FLAGS) --workdir=$(WORK_DIR) butterfly_escape_top

# Elaborate testbench
elaborate-tb: analyze-tb
	@echo "=== Elaborating testbench ==="
	$(GHDL) -e $(GHDL_FLAGS) --workdir=$(WORK_DIR) tb_butterfly_escape

# Run simulation (basic testbench)
simulate: elaborate-tb
	@echo "=== Running simulation ==="
	$(GHDL) -r $(GHDL_FLAGS) --workdir=$(WORK_DIR) tb_butterfly_escape \
		--vcd=wave.vcd --stop-time=100ms

# Elaborate extended testbench
elaborate-tb-ext: analyze-tb
	@echo "=== Elaborating extended testbench ==="
	$(GHDL) -e $(GHDL_FLAGS) --workdir=$(WORK_DIR) tb_butterfly_escape_extended

# Run extended simulation
simulate-ext: elaborate-tb-ext
	@echo "=== Running extended simulation ==="
	$(GHDL) -r $(GHDL_FLAGS) --workdir=$(WORK_DIR) tb_butterfly_escape_extended \
		--vcd=wave_extended.vcd --stop-time=500ms

# Quick syntax check
check:
	@echo "=== Syntax check ==="
	@for src in $(ALL_SRCS); do \
		echo "Checking $$src..."; \
		$(GHDL) -s $(GHDL_FLAGS) $$src || exit 1; \
	done
	@echo "=== All files passed syntax check ==="

# Clean generated files
clean:
	@echo "=== Cleaning ==="
	rm -rf $(WORK_DIR)
	rm -f *.cf *.vcd *.ghw
	rm -f butterfly_escape_top tb_butterfly_escape

# Help
help:
	@echo "Butterfly Escape - CAD Project Makefile"
	@echo ""
	@echo "Targets:"
	@echo "  all          - Analyze all source files (default)"
	@echo "  analyze      - Analyze (compile) all VHDL sources"
	@echo "  analyze-tb   - Analyze including testbench"
	@echo "  elaborate    - Elaborate top-level design"
	@echo "  elaborate-tb - Elaborate testbench"
	@echo "  simulate     - Run simulation and generate VCD"
	@echo "  check        - Quick syntax check"
	@echo "  clean        - Remove generated files"
	@echo "  help         - Show this help"
	@echo ""
	@echo "Requirements: GHDL"
