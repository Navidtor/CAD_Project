# Butterfly Escape - CAD Final Project

## University of Guilan - Computer Engineering Department

### Computer-Aided Design (CAD) Final Project - Fall 2025

---

## 📖 Project Overview

**Butterfly Escape** is a Zuma-style puzzle game implemented entirely in VHDL for FPGA boards. Players shoot colored balls from a rotating shooter to match 3 or more same-colored balls in a moving chain, causing them to be eliminated.

### Key Features

- ✅ Full game logic in synthesizable VHDL
- ✅ VGA graphics output (640x480 @ 60Hz)
- ✅ 4 ball colors + 2 special ball types
- ✅ Random path generation using LFSR
- ✅ 7-segment display for score and status
- ✅ Compatible with ISE 14.7 (PosedgeOne/Spartan-6) and Quartus Prime

---

## 🎮 Game Rules

### Objective

Eliminate 10 or more balls before the chain fills the path.

### Gameplay

1. A chain of colored balls moves along a curved path
2. Use buttons to rotate the shooter and fire balls
3. When your ball hits the chain, it inserts at that position
4. Match 3+ same-colored balls to eliminate them
5. Eliminate 10 balls to WIN, or let the chain fill to LOSE

### Controls (Active-Low Buttons)

| Button | Function                  |
| ------ | ------------------------- |
| KEY[0] | Reset Game                |
| KEY[1] | Start Game / Swap Ball    |
| KEY[2] | Rotate Shooter Left (CCW) |
| KEY[3] | Rotate Shooter Right (CW) |

### Switches

| Switch | Function                      |
| ------ | ----------------------------- |
| SW[0]  | Enable Random Path Generation |

---

## 📊 Technical Specifications

| Parameter          | Value                        |
| ------------------ | ---------------------------- |
| Language           | VHDL (VHDL-93 compatible)    |
| Target Board       | PosedgeOne + LogiX1 Megawing |
| FPGA               | Spartan-6 XC6SLX9-TQG144     |
| Clock              | 24 MHz                       |
| VGA Resolution     | 640 x 480 @ ~58Hz            |
| Color Depth        | 6-bit (RGB 2-2-2)            |
| Max Balls in Chain | 8                            |
| Ball Colors        | 4 regular + 2 special        |
| Path Points        | 32                           |
| Win Condition      | Eliminate 10+ balls          |
| Resource Usage     | ~76% slices                  |

---

## 📁 Project Structure

```
butterfly_escape/
├── src/
│   ├── core/
│   │   ├── butterfly_escape_pkg.vhd    # Constants, types, functions
│   │   └── butterfly_escape_top.vhd    # Top-level entity
│   ├── graphics/
│   │   ├── vga_controller.vhd          # VGA timing (640x480@60Hz)
│   │   └── pixel_renderer.vhd          # Pixel color generation
│   ├── game/
│   │   ├── path_generator.vhd          # Ball path coordinates
│   │   ├── ball_chain.vhd              # Chain management
│   │   ├── shooter.vhd                 # Player shooter control
│   │   ├── collision_detector.vhd      # Ball collision detection
│   │   ├── match_remover.vhd           # 3+ match detection
│   │   └── game_controller.vhd         # Game state machine
│   ├── input/
│   │   ├── button_debouncer.vhd        # Button debouncing
│   │   └── input_controller.vhd        # Input processing
│   └── utils/
│       ├── lfsr_random.vhd             # Random number generator
│       └── clock_divider.vhd           # Clock division
├── testbench/
│   └── tb_butterfly_escape.vhd         # Simulation testbench
├── constraints/
│   ├── de0cv_pins.qsf                  # Altera DE0-CV pins
│   └── spartan6_pins.ucf               # PosedgeOne + LogiX1 Megawing pins
├── docs/
│   ├── IMPLEMENTATION_PLAN.md          # Development phases
│   ├── REQUIREMENTS_VERIFICATION.md    # Requirements checklist
│   ├── ISE_COMPATIBILITY.md            # Xilinx ISE 14.7 guide
│   └── USER_GUIDE.md                   # Hardware setup guide
├── butterfly_escape.xise               # Xilinx ISE project
├── Makefile                            # GHDL simulation
└── README.md                           # This file
```

---

## 🔧 Quick Start

### For Xilinx ISE 14.7 (PosedgeOne Board)

```
1. Open butterfly_escape.xise in ISE
2. Edit STUDENT_ID1/STUDENT_ID2 in butterfly_escape_top.vhd
3. Attach LogiX1 Megawing to W1 + W2 connectors
4. Synthesize → Implement → Generate Programming File
5. Download .bit file to FPGA using iMPACT
```

### For Altera Quartus (DE0-CV)

```
1. Create new Quartus project
2. Add all .vhd files (package first)
3. Import de0cv_pins.qsf
4. Compile → Program
```

### For Simulation (GHDL)

```bash
make analyze      # Compile all files
make elaborate-tb # Elaborate testbench
make simulate     # Run simulation
```

---

## ✨ Implemented Features

### Mandatory Features (100%)

- [x] Closed curve ball path
- [x] Ball chain with timed spawning
- [x] Rotating shooter with firing
- [x] Collision detection and ball insertion
- [x] 3+ same-color match removal
- [x] Chain compression after removal
- [x] Win condition (10+ eliminations)
- [x] Lose condition (chain fills path)
- [x] Student ID display on reset
- [x] LOSE/BOrd display on game end

### Optional Features (100%)

- [x] Explosion Ball (destroys 3 nearby)
- [x] Pierce Ball (destroys 6 behind)
- [x] Random path generation (LFSR)

---

## 🎯 Student ID Configuration

Edit the generics in `src/core/butterfly_escape_top.vhd`:

```vhdl
generic (
    STUDENT_ID1 : std_logic_vector(7 downto 0) := x"41";  -- Student 1 last 2 digits
    STUDENT_ID2 : std_logic_vector(7 downto 0) := x"42"   -- Student 2 last 2 digits
);
```

**Example:** For student numbers 14012341 and 14012342:

- `STUDENT_ID1 := x"41"` (hex for 41)
- `STUDENT_ID2 := x"42"` (hex for 42)

---

## 📚 Documentation

| Document                                                          | Description                          |
| ----------------------------------------------------------------- | ------------------------------------ |
| [USER_GUIDE.md](docs/USER_GUIDE.md)                               | Complete hardware setup instructions |
| [ISE_COMPATIBILITY.md](docs/ISE_COMPATIBILITY.md)                 | Xilinx ISE 14.7 specific guide       |
| [IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md)             | Development phases and architecture  |
| [REQUIREMENTS_VERIFICATION.md](docs/REQUIREMENTS_VERIFICATION.md) | Requirements compliance checklist    |

---

## 📦 Submission

Package the project as:

```
CADProject_Name1_Name2.zip
```

Upload to: https://www.dropbox.com/request/3knDRN3iOOxdTWABo7Nh

**Deadline:** January 26, 2025 (6 Bahman)

---

## 👥 Team

**Instructor:** Mehdi Aminian  
**TAs:** Ahmadreza Hosseini, Mohammad Eisazadeh, Behraz Fereshteh Saniee, Mahak Mohammadi, Pourya Nobakht

---

## 📄 License

This project is for educational purposes at the University of Guilan.

---

**Total VHDL Code:** 3,462 lines across 15 modules

Good luck! 🎮
