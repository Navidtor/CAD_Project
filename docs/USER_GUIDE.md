# Butterfly Escape - Complete User Guide

## Hardware Implementation and Usage Manual

This guide provides step-by-step instructions for implementing the Butterfly Escape game on real FPGA hardware.

---

## Table of Contents

1. [Hardware Requirements](#hardware-requirements)
2. [Software Requirements](#software-requirements)
3. [Xilinx ISE 14.7 Setup](#xilinx-ise-147-setup)
4. [Altera Quartus Setup](#altera-quartus-setup)
5. [Pin Assignment Configuration](#pin-assignment-configuration)
6. [Synthesis and Implementation](#synthesis-and-implementation)
7. [Programming the FPGA](#programming-the-fpga)
8. [Hardware Connections](#hardware-connections)
9. [Playing the Game](#playing-the-game)
10. [Troubleshooting](#troubleshooting)

---

## 1. Hardware Requirements

### Target FPGA Board

#### PosedgeOne + LogiX1 Megawing (Primary Target)

- **FPGA:** Spartan-6 XC6SLX9-TQG144-2C
- **Clock:** 24 MHz on-board oscillator
- **Features (with LogiX1 Megawing):**
  - 4-digit multiplexed 7-segment display
  - 4 push buttons (PB0-PB3) + on-board USER_PB
  - 8 DIP switches
  - 8 LEDs
  - VGA output (6-bit: 2 bits per R/G/B channel)

#### Alternative: Altera DE0-CV

- **FPGA:** Cyclone V 5CEBA4F23C7
- **Features:**
  - 6 seven-segment displays
  - 4 push buttons, 10 slide switches
  - 10 red LEDs
  - VGA connector (12-bit color)
  - 50 MHz oscillator

### Additional Equipment

| Item         | Description                                  |
| ------------ | -------------------------------------------- |
| VGA Monitor  | Any monitor with VGA input (640x480 minimum) |
| VGA Cable    | Standard 15-pin VGA cable                    |
| USB Cable    | USB-B for PosedgeOne JTAG programming        |
| Power Supply | USB-powered (PosedgeOne)                     |

---

## 2. Software Requirements

### For Xilinx Spartan-6

- **Xilinx ISE Design Suite 14.7** (WebPACK Edition - Free)
  - Download: [Xilinx Downloads](https://www.xilinx.com/support/download/index.html/content/xilinx/en/downloadNav/vivado-design-tools/archive-ise.html)
  - Windows 7/8/10 compatible (use Windows 10 compatibility mode if needed)

### For Altera DE0-CV

- **Intel Quartus Prime Lite** (Free)
  - Download: [Intel FPGA Downloads](https://www.intel.com/content/www/us/en/software-kit/download/fpga-software-download.html)
  - Version 20.1 or later recommended

### For Simulation (Optional)

- **GHDL** - Open source VHDL simulator
- **GTKWave** - Waveform viewer

---

## 3. PosedgeOne + ISE 14.7 Setup

### Step 1: Install ISE 14.7

1. Download ISE Design Suite 14.7 from Xilinx website
2. Run the installer as Administrator
3. Select "ISE WebPACK" (free license)
4. Install to default location: `C:\Xilinx\14.7`
5. Install cable drivers when prompted

### Step 2: Open the Project

1. Launch ISE Design Suite (ISE Project Navigator)
2. **File → Open Project**
3. Navigate to `butterfly_escape.xise`
4. Click **Open**

### Step 3: Verify Device Settings

The project is pre-configured for PosedgeOne:

- **Family:** Spartan6
- **Device:** xc6slx9
- **Package:** tqg144
- **Speed:** -2

### Step 4: Attach LogiX1 Megawing

1. Power off the PosedgeOne board
2. Connect LogiX1 Megawing to **W1** and **W2** wing connectors
3. Ensure proper alignment (GND and power pins match)

### Step 5: Update Student IDs

1. Open `src/core/butterfly_escape_top.vhd`
2. Find the generic section (lines 17-21)
3. Change `x"41"` and `x"42"` to your student ID last 2 digits
4. Save the file

### Step 4: Update Student IDs

1. Open `src/core/butterfly_escape_top.vhd`
2. Find the generic section (lines 17-21):

```vhdl
generic (
    STUDENT_ID1 : std_logic_vector(7 downto 0) := x"41";
    STUDENT_ID2 : std_logic_vector(7 downto 0) := x"42"
);
```

3. Change `x"41"` and `x"42"` to your student ID last 2 digits
4. Save the file

### Step 5: Update Pin Assignments

1. Open `constraints/spartan6_pins.ucf`
2. Modify pin locations to match your specific board
3. Common pins to verify:
   - Clock input
   - VGA outputs (R, G, B, HS, VS)
   - Button inputs (KEY)
   - Seven-segment outputs (HEX)
   - LED outputs (LEDR)
   - Switch inputs (SW)

---

## 4. Altera Quartus Setup

### Step 1: Install Quartus Prime

1. Download Quartus Prime Lite Edition
2. Run installer as Administrator
3. Include Cyclone V device support
4. Install USB-Blaster drivers

### Step 2: Create New Project

1. Launch Quartus Prime
2. **File → New Project Wizard**
3. Set project directory and name: `butterfly_escape`
4. Click **Next**

### Step 3: Add Design Files

1. On "Add Files" page, click **Add All**
2. Navigate to project folder and add:
   - All `.vhd` files from `src/` directory
   - **IMPORTANT:** Add `butterfly_escape_pkg.vhd` first
3. Click **Next**

### Step 4: Select Device

1. Family: **Cyclone V**
2. Device: **5CEBA4F23C7**
3. Click **Finish**

### Step 5: Import Pin Assignments

1. **Assignments → Import Assignments**
2. Select `constraints/de0cv_pins.qsf`
3. Click **OK**

### Step 6: Update Student IDs

Same as Step 4 in ISE setup.

---

### VGA Connector Pinout (LogiX1 Megawing)

The LogiX1 Megawing provides **6-bit VGA** (2 bits per channel):

| Signal | FPGA Pin | Description     |
| ------ | -------- | --------------- |
| R[0]   | P79      | Red bit 0       |
| R[1]   | P80      | Red bit 1       |
| G[0]   | P81      | Green bit 0     |
| G[1]   | P82      | Green bit 1     |
| B[0]   | P83      | Blue bit 0      |
| B[1]   | P84      | Blue bit 1      |
| HSYNC  | P87      | Horizontal sync |
| VSYNC  | P85      | Vertical sync   |

> **Note:** The design outputs 4 bits per channel, but only the lower 2 bits are connected to the VGA DAC.

### Button Mapping (LogiX1 Megawing)

| Port   | Function     | Physical           | FPGA Pin |
| ------ | ------------ | ------------------ | -------- |
| KEY[0] | Reset        | USER_PB (on-board) | P133     |
| KEY[1] | Start/Swap   | PB0                | P78      |
| KEY[2] | Rotate Left  | PB1                | P75      |
| KEY[3] | Rotate Right | PB2                | P67      |

### DIP Switch Mapping

| Port    | Function    | FPGA Pin |
| ------- | ----------- | -------- |
| SW[0]   | Random Path | P51      |
| SW[1-7] | Reserved    | P48-P59  |

### LED Mapping

| LED      | Indicates   | FPGA Pin  |
| -------- | ----------- | --------- |
| LED[5:0] | Ball count  | P132-P123 |
| LED[6]   | Ball flying | P121      |
| LED[7]   | Game active | P120      |

### Button Mapping

| Port   | Function     | Board Label |
| ------ | ------------ | ----------- |
| KEY[0] | Reset        | KEY0        |
| KEY[1] | Start/Swap   | KEY1        |
| KEY[2] | Rotate Left  | KEY2        |
| KEY[3] | Rotate Right | KEY3        |

### 7-Segment Display (LogiX1 - Multiplexed)

The LogiX1 Megawing has a **4-digit multiplexed** 7-segment display:

| Anode | FPGA Pin | Display Position |
| ----- | -------- | ---------------- |
| AN[0] | P46      | Rightmost        |
| AN[1] | P45      | Center-right     |
| AN[2] | P41      | Center-left      |
| AN[3] | P32      | Leftmost         |

Segment pins (shared): P47, P43, P34, P40, P35, P44, P30, P33

> **Note:** Current design drives segments directly. For proper multiplexed display, additional logic would be needed.

---

## 6. Synthesis and Implementation

### For ISE 14.7

#### Step 1: Synthesize

1. In the Hierarchy panel, select `butterfly_escape_top`
2. In the Processes panel, double-click **Synthesize - XST**
3. Wait for completion (2-5 minutes)
4. Check for errors in the console

#### Step 2: Implement

1. Double-click **Implement Design**
2. This runs: Translate → Map → Place & Route
3. Wait for completion (5-10 minutes)

#### Step 3: Generate Bitstream

1. Double-click **Generate Programming File**
2. This creates `butterfly_escape_top.bit`

### For Quartus Prime

#### Step 1: Compile

1. **Processing → Start Compilation**
2. Or press **Ctrl+L**
3. Wait for completion (5-10 minutes)

#### Step 2: Check Results

1. Review compilation report
2. Check timing analysis (should meet timing)
3. Verify resource usage

---

## 7. Programming the FPGA

### For ISE 14.7 (Impact)

1. Connect FPGA board via USB
2. Power on the board
3. **Tools → iMPACT**
4. Double-click **Boundary Scan**
5. Right-click and select **Initialize Chain**
6. Assign `butterfly_escape_top.bit` to FPGA
7. Right-click FPGA and select **Program**

### For Quartus Prime (Programmer)

1. Connect DE0-CV board via USB
2. Power on the board
3. **Tools → Programmer**
4. Click **Hardware Setup**
5. Select **USB-Blaster**
6. Click **Add File** and select `.sof` file
7. Check **Program/Configure**
8. Click **Start**

---

## 8. Hardware Connections

### Physical Setup

```
┌─────────────────────────────────────────────────────┐
│                    VGA MONITOR                       │
│                  ┌───────────┐                       │
│                  │  DISPLAY  │                       │
│                  │  640x480  │                       │
│                  └─────┬─────┘                       │
│                        │ VGA Cable                   │
│                        ▼                             │
│  ┌──────────────────────────────────────────────┐   │
│  │              FPGA BOARD                       │   │
│  │  ┌────────────────────────────────────────┐  │   │
│  │  │  HEX5 HEX4 HEX3 HEX2 HEX1 HEX0        │  │   │
│  │  │   [4] [1]  [ ]  [ ]  [4] [2]          │  │   │
│  │  └────────────────────────────────────────┘  │   │
│  │                                              │   │
│  │  [SW9][SW8][SW7][SW6][SW5][SW4][SW3][SW2][SW1][SW0]
│  │                                              │   │
│  │  (LED9)(LED8)(LED7)(LED6)(LED5)...(LED0)    │   │
│  │                                              │   │
│  │  [KEY3] [KEY2] [KEY1] [KEY0]                │   │
│  │  Right  Left   Start  Reset                 │   │
│  └──────────────────────────────────────────────┘   │
│           │                                         │
│           │ USB (Programming + Power)               │
│           ▼                                         │
│      ┌─────────┐                                    │
│      │   PC    │                                    │
│      └─────────┘                                    │
└─────────────────────────────────────────────────────┘
```

### Connection Checklist

- [ ] USB cable connected to FPGA board
- [ ] USB cable connected to PC
- [ ] VGA cable connected to FPGA board
- [ ] VGA cable connected to monitor
- [ ] Monitor powered on and set to VGA input
- [ ] FPGA board powered on (check power LED)

---

## 9. Playing the Game

### Starting Up

1. **Power on** the FPGA board
2. **Program** the FPGA with the bitstream
3. **Connect** VGA monitor
4. The display should show:
   - 7-segment: Your student IDs
   - VGA: Game screen with path and shooter
   - LEDs: All off initially

### Game Flow

```
┌─────────────────┐
│   POWER ON      │
│ (Student IDs    │
│  displayed)     │
└────────┬────────┘
         │ Press KEY[1]
         ▼
┌─────────────────┐
│   GAME START    │
│ (Balls spawn,   │
│  chain moves)   │
└────────┬────────┘
         │
    ┌────┴────┐
    │         │
    ▼         ▼
┌───────┐ ┌───────┐
│  WIN  │ │ LOSE  │
│"BOrd" │ │"LOSE" │
└───────┘ └───────┘
    │         │
    └────┬────┘
         │ Press KEY[0]
         ▼
    ┌─────────┐
    │  RESET  │
    └─────────┘
```

### Controls During Gameplay

| Action       | Button         | Effect                                  |
| ------------ | -------------- | --------------------------------------- |
| Rotate Left  | KEY[2] (hold)  | Shooter rotates counter-clockwise       |
| Rotate Right | KEY[3] (hold)  | Shooter rotates clockwise               |
| Fire Ball    | KEY[1] (press) | Launches current ball                   |
| Swap Ball    | KEY[1] (press) | When no ball flying, swaps current/next |

### Scoring

- Each eliminated ball adds to score
- Every 5 eliminations: Earn Explosion Ball (white)
- Every 10 eliminations: Earn Pierce Ball (magenta)
- Reach 10+ eliminations to WIN

### Special Balls

| Ball Type | Color   | Effect                         |
| --------- | ------- | ------------------------------ |
| Explosion | White   | Destroys 3 balls around impact |
| Pierce    | Magenta | Destroys 6 balls behind impact |

---

## 10. Troubleshooting

### No VGA Output

| Symptom      | Solution                                  |
| ------------ | ----------------------------------------- |
| Black screen | Check VGA cable connections to LogiX1     |
| No sync      | Verify HSYNC (P87) / VSYNC (P85) pins     |
| Wrong colors | Limited to 6-bit color on LogiX1          |
| Flickering   | 24 MHz clock gives ~58Hz refresh (normal) |

### Buttons Not Working

| Symptom           | Solution                               |
| ----------------- | -------------------------------------- |
| No response       | Buttons are Active-Low (press = 0)     |
| Multiple triggers | Debouncing is implemented, should work |
| Wrong function    | Check KEY pin assignments              |

### 7-Segment Issues

| Symptom         | Solution                  |
| --------------- | ------------------------- |
| All segments on | Outputs are Active-Low    |
| Wrong digits    | Check HEX pin assignments |
| Dim display     | Normal for some boards    |

### Synthesis Errors

| Error                 | Solution                               |
| --------------------- | -------------------------------------- |
| "Cannot find package" | Compile butterfly_escape_pkg.vhd first |
| "Type mismatch"       | Check signal width matches             |
| "Multiple drivers"    | Check for duplicate assignments        |

### Timing Failures

| Issue            | Solution                                 |
| ---------------- | ---------------------------------------- |
| Negative slack   | Reduce clock frequency or optimize logic |
| Setup violations | Add pipeline registers                   |
| Hold violations  | Usually auto-fixed by tools              |

---

## Appendix A: Expected Resource Usage

### PosedgeOne (XC6SLX9-TQG144)

| Resource        | Used   | Available | Utilization |
| --------------- | ------ | --------- | ----------- |
| Slices          | ~1,090 | 1,430     | ~76%        |
| Slice LUTs      | ~3,500 | 5,720     | ~61%        |
| Slice Registers | ~1,100 | 11,440    | ~10%        |
| Block RAM       | 1      | 32        | ~3%         |
| IOBs            | ~50    | 102       | ~49%        |

> Design optimized with MAX_BALLS=8 and PATH_POINTS=32 to fit XC6SLX9.

### Altera Cyclone V (DE0-CV)

| Resource       | Used   | Available | Utilization |
| -------------- | ------ | --------- | ----------- |
| Logic Elements | ~3,000 | 49,000    | ~6%         |
| Registers      | ~1,500 | 49,000    | ~3%         |
| Memory Bits    | ~8,000 | 1,677,312 | <1%         |
| PLLs           | 0      | 4         | 0%          |

---

## Appendix B: Simulation

### Using GHDL + GTKWave

```bash
# Compile
ghdl -a --std=93 src/core/butterfly_escape_pkg.vhd
ghdl -a --std=93 src/utils/*.vhd
ghdl -a --std=93 src/input/*.vhd
ghdl -a --std=93 src/graphics/*.vhd
ghdl -a --std=93 src/game/*.vhd
ghdl -a --std=93 src/core/butterfly_escape_top.vhd
ghdl -a --std=93 testbench/tb_butterfly_escape.vhd

# Elaborate
ghdl -e --std=93 tb_butterfly_escape

# Simulate (generate VCD file)
ghdl -r --std=93 tb_butterfly_escape --vcd=wave.vcd --stop-time=10ms

# View waveform
gtkwave wave.vcd
```

### Using ISE iSim

1. In ISE, select testbench file
2. Run **Simulate Behavioral Model**
3. Add signals to waveform
4. Run simulation

---

## Appendix C: Modifying the Game

### Changing Win Condition

In `src/core/butterfly_escape_pkg.vhd`:

```vhdl
constant WIN_SCORE : integer := 10;  -- Change to desired value
```

### Changing Ball Speed

In `src/core/butterfly_escape_pkg.vhd`:

```vhdl
constant CHAIN_SPEED : integer := 1;  -- Chain movement (1-3)
constant BALL_SPEED  : integer := 4;  -- Shot ball speed (2-8)
```

### Changing Colors

In `src/core/butterfly_escape_pkg.vhd`:

```vhdl
constant COLOR_RED    : std_logic_vector(11 downto 0) := x"F00";
constant COLOR_GREEN  : std_logic_vector(11 downto 0) := x"0F0";
-- Modify RGB values as needed (format: 0xRGB)
```

---

**Document Version:** 1.0  
**Last Updated:** December 2024  
**Compatible With:** ISE 14.7, Quartus Prime 20.1+
