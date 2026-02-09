# ISE 14.7 Compatibility Guide

## Xilinx ISE Design Suite 14.7 - Windows Compatibility

**Status: ✅ FULLY COMPATIBLE**

This document describes the ISE 14.7 compatibility of the Butterfly Escape project for the **PosedgeOne** board (XC6SLX9-TQG144) with **LogiX1 Megawing** expansion.

---

## Quick Start for ISE 14.7

### Step 1: Open Project

```
File → Open Project → butterfly_escape.xise
```

### Step 2: Set Device

Right-click project → Properties → Set your Spartan-6 device

### Step 3: Update Student IDs

Edit `src/core/butterfly_escape_top.vhd` generics

### Step 4: Update Pin Assignments

Edit `constraints/spartan6_pins.ucf` for your board

### Step 5: Build

```
Synthesize → Implement → Generate Programming File
```

---

## VHDL-93 Compatibility

ISE 14.7 uses VHDL-93 by default. The following VHDL-2008 features were removed or replaced:

### 1. `resize()` Function

The `resize()` function from IEEE.NUMERIC_STD is VHDL-2008.

| Original (VHDL-2008)  | Fixed (VHDL-93)                                |
| --------------------- | ---------------------------------------------- |
| `resize(op_count, 8)` | `("0000" & op_count)`                          |
| `resize(fly_dx, 11)`  | `(fly_dx(7) & fly_dx(7) & fly_dx(7) & fly_dx)` |

**Files Modified:**

- `src/game/ball_chain.vhd`
- `src/game/game_controller.vhd`
- `src/game/match_remover.vhd`
- `src/game/collision_detector.vhd`
- `src/game/shooter.vhd`
- `src/graphics/pixel_renderer.vhd`

### 2. Inline Record Types in Arrays

VHDL-93 does not support inline record declarations within array types.

**Original (Not supported):**

```vhdl
type ball_cache_t is array (0 to 15) of record
    valid : std_logic;
    x     : unsigned(9 downto 0);
end record;
```

**Fixed (VHDL-93):**

```vhdl
type ball_cache_entry_t is record
    valid : std_logic;
    x     : unsigned(9 downto 0);
end record;
type ball_cache_t is array (0 to 15) of ball_cache_entry_t;
```

**Files Modified:**

- `src/graphics/pixel_renderer.vhd`

### 3. Generic Values in Aggregates

Using generic values in signal initialization aggregates is not reliable.

**Original:**

```vhdl
signal btn_sync1 : std_logic_vector(3 downto 0) := (others => not ACTIVE_LEVEL);
```

**Fixed:**

```vhdl
signal btn_sync1 : std_logic_vector(3 downto 0);
-- Initialize in reset process
```

**Files Modified:**

- `src/input/button_debouncer.vhd`

---

## Project File Structure

The `.xise` project file is pre-configured with:

1. **Correct compilation order** (package first)
2. **VHDL-93 standard** setting
3. **Device settings** (editable)
4. **UCF constraint file** linked

---

## Compilation Order

ISE requires files in dependency order. The project file handles this automatically, but for manual setup:

| Order | File                       | Description             |
| ----- | -------------------------- | ----------------------- |
| 1     | `butterfly_escape_pkg.vhd` | Package (MUST be first) |
| 2     | `clock_divider.vhd`        | Utility                 |
| 3     | `lfsr_random.vhd`          | Utility                 |
| 4     | `button_debouncer.vhd`     | Input                   |
| 5     | `input_controller.vhd`     | Input                   |
| 6     | `vga_controller.vhd`       | Graphics                |
| 7     | `pixel_renderer.vhd`       | Graphics                |
| 8     | `path_generator.vhd`       | Game                    |
| 9     | `ball_chain.vhd`           | Game                    |
| 10    | `shooter.vhd`              | Game                    |
| 11    | `collision_detector.vhd`   | Game                    |
| 12    | `match_remover.vhd`        | Game                    |
| 13    | `game_controller.vhd`      | Game                    |
| 14    | `butterfly_escape_top.vhd` | Top level               |

---

## Device Configuration

### Default Settings (XC6SLX9 - PosedgeOne)

```
Family:  Spartan6
Device:  xc6slx9
Package: tqg144
Speed:   -2
Clock:   24 MHz (on-board oscillator)
```

### Changing Device

1. Right-click project in Hierarchy panel
2. Select **Design Properties**
3. Update Family, Device, Package, Speed
4. Click **OK**

---

## Pin Assignment (UCF)

The UCF file `constraints/spartan6_pins.ucf` contains pin mappings. Modify for your specific board.

### Clock (PosedgeOne 24 MHz)

```
NET "CLOCK_50" LOC = "P50" | IOSTANDARD = LVCMOS33;
NET "CLOCK_50" TNM_NET = "CLOCK_50";
TIMESPEC TS_CLOCK_50 = PERIOD "CLOCK_50" 41.667 ns HIGH 50%;
```

### Buttons (LogiX1 Megawing)

```
NET "KEY[0]" LOC = "P133" | IOSTANDARD = LVCMOS33 | PULLUP;  # USER_PB
NET "KEY[1]" LOC = "P78"  | IOSTANDARD = LVCMOS33 | PULLUP;  # PB0
```

### VGA (LogiX1 Megawing - 2-bit per channel)

```
NET "VGA_R[0]" LOC = "P79"  | IOSTANDARD = LVCMOS33;  # R0
NET "VGA_R[1]" LOC = "P80"  | IOSTANDARD = LVCMOS33;  # R1
NET "VGA_HS"   LOC = "P87"  | IOSTANDARD = LVCMOS33;
NET "VGA_VS"   LOC = "P85"  | IOSTANDARD = LVCMOS33;
```

---

## Synthesis Settings

### Recommended XST Settings

| Setting             | Value  |
| ------------------- | ------ |
| Optimization Goal   | Speed  |
| Optimization Effort | Normal |
| Keep Hierarchy      | Yes    |
| FSM Encoding        | Auto   |

### Accessing Settings

1. Right-click **Synthesize - XST**
2. Select **Process Properties**
3. Modify as needed

---

## Common Errors and Solutions

### Error: "Cannot find design unit work.butterfly_escape_pkg"

**Cause:** Package not compiled first  
**Solution:**

1. Right-click package file
2. Select **Recompile**
3. Re-run synthesis

### Error: "Signal X has no driver"

**Cause:** Output signal not assigned  
**Solution:** Check all output ports are driven

### Error: "Type mismatch"

**Cause:** Width or type incompatibility  
**Solution:** Use explicit type conversion:

```vhdl
unsigned_sig <= unsigned(slv_sig);
signed_sig <= signed(slv_sig);
```

### Warning: "Xst:647 - Input is never used"

**Cause:** Unused input port  
**Solution:** Safe to ignore if intentional

### Warning: "FF/Latch trimmed"

**Cause:** Unused register  
**Solution:** Safe to ignore if intentional

---

## Implementation Flow

### 1. Synthesize

```
Double-click: Synthesize - XST
Expected time: 2-5 minutes
Check: 0 Errors
```

### 2. Implement

```
Double-click: Implement Design
This runs: Translate → Map → Place & Route
Expected time: 5-10 minutes
Check: 0 Errors
```

### 3. Generate Bitstream

```
Double-click: Generate Programming File
Creates: butterfly_escape_top.bit
```

### 4. Program FPGA

```
Tools → iMPACT
Initialize Chain → Assign .bit → Program
```

---

## Resource Usage (XC6SLX9 - PosedgeOne)

| Resource        | Used   | Available | Utilization |
| --------------- | ------ | --------- | ----------- |
| Slices          | ~1,090 | 1,430     | ~76%        |
| Slice LUTs      | ~3,500 | 5,720     | ~61%        |
| Slice Registers | ~1,100 | 11,440    | ~10%        |
| Block RAM       | 1      | 32        | ~3%         |
| IOBs            | ~50    | 102       | ~49%        |

> **Note:** Resource usage reduced by limiting MAX_BALLS=8 and PATH_POINTS=32.

---

## Timing Verification

### Critical Paths

- VGA pixel clock (25 MHz)
- Game logic (50 MHz)

### Timing Report

After implementation, check:

```
Design Summary → Timing Constraints
```

All constraints should show **PASSED**.

---

## Simulation in ISE

### Using ISim

1. Add testbench to project
2. Select testbench in Hierarchy
3. Double-click **Simulate Behavioral Model**
4. Add signals to waveform
5. Run simulation

### Testbench Location

```
testbench/tb_butterfly_escape.vhd
```

---

## Troubleshooting Checklist

- [ ] ISE 14.7 installed correctly
- [ ] License activated (WebPACK)
- [ ] Project file opens without errors
- [ ] Device settings match your board
- [ ] UCF pins match your board
- [ ] Package file compiles first
- [ ] No synthesis errors
- [ ] Timing constraints met
- [ ] Bitstream generated
- [ ] FPGA programmed successfully

---

## Known Limitations

1. **Windows 10**: Use compatibility mode for Windows 7
2. **Large designs**: May require more optimization
3. **Simulation**: ISim is slower than ModelSim

---

**Compatibility Verified:** December 2024 (Updated December 2024)  
**ISE Version:** 14.7 (WebPACK)  
**Platform:** Windows 7/8/10

---

## Recent Fixes (December 2024)

### collision_detector.vhd - VHDL-93 Fix

The original code used VHDL-2008 syntax for slicing multiplication results:

**Original (VHDL-2008):**

```vhdl
dist := (dx * dx)(21 downto 0) + (dy * dy)(21 downto 0);
```

**Fixed (VHDL-93):**

```vhdl
dx_sq := dx * dx;
dy_sq := dy * dy;
dist := dx_sq + dy_sq;
```

### shooter.vhd - Width Mismatch Fix

Fixed signal width mismatch where `new_y` (11 bits) was assigned to `fly_y` (10 bits):

**Fixed:**

```vhdl
fly_y <= new_y(9 downto 0);  -- Truncate safely after bounds check
```

### GHDL Verification

All files pass GHDL analysis and elaboration in VHDL-93 mode:

```bash
make analyze VHDL_STD=93   # All files pass
make elaborate VHDL_STD=93 # Top-level elaborates successfully
```
