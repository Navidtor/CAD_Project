# Butterfly Escape - CAD Final Project

## University of Guilan - Computer Engineering Department

### Computer-Aided Design (CAD) Final Project - Fall 2025

---

## Project Overview

**Butterfly Escape** is a Zuma-style puzzle game implemented entirely in VHDL for FPGA boards. Players shoot colored balls from a rotating shooter to match 3 or more same-colored balls in a moving chain, causing them to be eliminated.

### Key Features

- Full game logic in synthesizable VHDL
- VGA graphics output (640x480 @ 60Hz)
- 4 ball colors + 2 special ball types
- Random path generation using LFSR
- 7-segment display for score and status
- Compatible with ISE 14.7 (PosedgeOne/Spartan-6) and Quartus Prime (DE0-CV)

---

## Game Rules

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
| KEY[1] | Start Game / Fire Ball    |
| KEY[2] | Rotate Shooter Left (CCW) |
| KEY[3] | Rotate Shooter Right (CW) |

### Switches

| Switch | Function                      |
| ------ | ----------------------------- |
| SW[0]  | Enable Random Path Generation |

### Special Balls

| Ball Type | Color   | Earned Every    | Effect                         |
| --------- | ------- | --------------- | ------------------------------ |
| Explosion | White   | 5 eliminations  | Destroys 3 balls around impact |
| Pierce    | Magenta | 10 eliminations | Destroys 6 balls behind impact |

---

## Technical Specifications

| Parameter          | Value                         |
| ------------------ | ----------------------------- |
| Language           | VHDL (VHDL-93 compatible)     |
| Target Board       | PosedgeOne + LogiX1 Megawing  |
| FPGA               | Spartan-6 XC6SLX9-TQG144      |
| Clock              | 24 MHz                        |
| VGA Resolution     | 640 x 480 @ ~58Hz             |
| Color Depth        | 6-bit (RGB 2-2-2)             |
| Max Balls in Chain | 8                             |
| Ball Colors        | 4 regular + 2 special         |
| Path Points        | 512                           |
| Win Condition      | Eliminate 10+ balls           |
| Total VHDL Code    | 3,462 lines across 15 modules |

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                    butterfly_escape_top                          │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │                     CLOCK & RESET                         │   │
│  │  ┌──────────────┐  ┌──────────────┐                      │   │
│  │  │clock_divider │  │ lfsr_random  │                      │   │
│  │  │  50MHz→25MHz │  │  32-bit LFSR │                      │   │
│  │  └──────────────┘  └──────────────┘                      │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                  │
│  ┌──────────────────┐  ┌──────────────────────────────────┐    │
│  │  INPUT SECTION   │  │        GRAPHICS SECTION          │    │
│  │ ┌──────────────┐ │  │ ┌──────────────┐ ┌────────────┐ │    │
│  │ │button_debounce│ │  │ │vga_controller│ │pixel_render│ │    │
│  │ └──────────────┘ │  │ │  640x480@60  │ │  RGB out   │ │    │
│  │ ┌──────────────┐ │  │ └──────────────┘ └────────────┘ │    │
│  │ │input_control │ │  └──────────────────────────────────┘    │
│  │ │ KEY, SW      │ │                                          │
│  │ └──────────────┘ │  ┌──────────────────────────────────┐    │
│  └──────────────────┘  │         GAME LOGIC SECTION       │    │
│                        │ ┌────────────┐ ┌──────────────┐  │    │
│                        │ │path_gen    │ │ ball_chain   │  │    │
│                        │ │512 points  │ │ 64 balls max │  │    │
│                        │ └────────────┘ └──────────────┘  │    │
│                        │ ┌────────────┐ ┌──────────────┐  │    │
│                        │ │shooter     │ │collision_det │  │    │
│                        │ │360° rotate │ │ hit detect   │  │    │
│                        │ └────────────┘ └──────────────┘  │    │
│                        │ ┌────────────┐ ┌──────────────┐  │    │
│                        │ │match_remove│ │game_control  │  │    │
│                        │ │ 3+ detect  │ │ state machine│  │    │
│                        │ └────────────┘ └──────────────┘  │    │
│                        └──────────────────────────────────┘    │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │                      OUTPUTS                              │   │
│  │   VGA_R[3:0]  VGA_G[3:0]  VGA_B[3:0]  VGA_HS  VGA_VS     │   │
│  │   HEX5  HEX4  HEX3  HEX2  HEX1  HEX0  LEDR[9:0]         │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

---

## Module Descriptions

### Core Modules

| Module                     | Lines | Description                               |
| -------------------------- | ----- | ----------------------------------------- |
| `butterfly_escape_pkg.vhd` | 317   | Constants, types, utility functions       |
| `butterfly_escape_top.vhd` | 445   | Top-level entity, component instantiation |

### Graphics Modules

| Module               | Lines | Description                           |
| -------------------- | ----- | ------------------------------------- |
| `vga_controller.vhd` | 149   | VGA timing generation (800x525 total) |
| `pixel_renderer.vhd` | 294   | Pixel color computation pipeline      |

### Game Logic Modules

| Module                   | Lines | Description                          |
| ------------------------ | ----- | ------------------------------------ |
| `path_generator.vhd`     | 255   | 512-point closed curve path          |
| `ball_chain.vhd`         | 313   | Chain management, spawn, compress    |
| `shooter.vhd`            | 325   | Angle control, firing, special balls |
| `collision_detector.vhd` | 164   | Flying ball vs chain collision       |
| `match_remover.vhd`      | 259   | 3+ same-color detection/removal      |
| `game_controller.vhd`    | 241   | Game states, scoring, display        |

### Input Modules

| Module                 | Lines | Description                  |
| ---------------------- | ----- | ---------------------------- |
| `button_debouncer.vhd` | 141   | Mechanical button debouncing |
| `input_controller.vhd` | 141   | Button/switch processing     |

### Utility Modules

| Module              | Lines | Description                         |
| ------------------- | ----- | ----------------------------------- |
| `lfsr_random.vhd`   | 76    | 32-bit LFSR pseudo-random generator |
| `clock_divider.vhd` | 134   | Clock enable generation             |

---

## State Machine Diagrams

### Game Controller

```
         ┌─────────────────────────────────────┐
         │                                     │
         ▼                                     │
    ┌─────────┐     KEY[1]      ┌─────────┐   │
    │  INIT   │ ───────────────▶│  READY  │   │
    │(Show ID)│                 │         │   │
    └─────────┘                 └────┬────┘   │
         ▲                           │        │
         │                           │ Auto   │
         │                           ▼        │
         │                      ┌─────────┐   │
         │                      │ PLAYING │   │
         │                      │         │   │
         │                      └────┬────┘   │
         │                           │        │
         │            ┌──────────────┼──────────────┐
         │            │              │              │
         │            ▼              │              ▼
         │       ┌─────────┐        │         ┌─────────┐
         │       │   WIN   │        │         │  LOSE   │
         │       │ "BOrd"  │        │         │ "LOSE"  │
         │       └────┬────┘        │         └────┬────┘
         │            │             │              │
         │            │   KEY[0] (Reset)           │
         └────────────┴─────────────┴──────────────┘
```

### Ball Chain

```
    ┌─────────┐
    │  IDLE   │◀─────────────────────────────────┐
    └────┬────┘                                  │
         │                                       │
    ┌────┴────┬────────────┬────────────┬───────┤
    │         │            │            │       │
    ▼         ▼            ▼            ▼       │
┌──────┐  ┌──────┐    ┌────────┐  ┌─────────┐  │
│ MOVE │  │SPAWN │    │ INSERT │  │ REMOVE  │  │
│      │  │      │    │        │  │         │  │
└──┬───┘  └──┬───┘    └───┬────┘  └────┬────┘  │
   │         │            │            │       │
   └────┬────┘            │            ▼       │
        │                 │       ┌─────────┐  │
        │                 │       │COMPRESS │  │
        │                 │       └────┬────┘  │
        │                 │            │       │
        └─────────────────┴────────────┴───────┘
```

---

## Project Structure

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
│   ├── REQUIREMENTS_VERIFICATION.md    # Requirements checklist
│   ├── ISE_COMPATIBILITY.md            # Xilinx ISE 14.7 guide
│   └── USER_GUIDE.md                   # Hardware setup guide
├── butterfly_escape.xise               # Xilinx ISE project
├── Makefile                            # GHDL simulation
└── README.md                           # This file
```

---

## Quick Start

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

## Student ID Configuration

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

## ISE Compilation Order

ISE requires files in dependency order. The `.xise` project file handles this automatically, but for manual setup:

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

## Timing Analysis

### VGA Timing (640x480 @ 60Hz)

| Parameter     | Value      | Calculation          |
| ------------- | ---------- | -------------------- |
| Pixel Clock   | 25.175 MHz | Standard VGA         |
| H Display     | 640 pixels | Active video         |
| H Front Porch | 16 pixels  |                      |
| H Sync        | 96 pixels  | Active low           |
| H Back Porch  | 48 pixels  |                      |
| H Total       | 800 pixels | 31.778 kHz line rate |
| V Display     | 480 lines  | Active video         |
| V Front Porch | 10 lines   |                      |
| V Sync        | 2 lines    | Active low           |
| V Back Porch  | 33 lines   |                      |
| V Total       | 525 lines  | 60.317 Hz refresh    |

### Game Timing

| Event           | Frequency | Period   |
| --------------- | --------- | -------- |
| Frame Update    | 60 Hz     | 16.67 ms |
| Ball Spawn      | 1 Hz      | 1000 ms  |
| Chain Movement  | 60 Hz     | 16.67 ms |
| Button Debounce | -         | 10 ms    |

---

## Resource Utilization

### Xilinx Spartan-6 (XC6SLX9 - PosedgeOne)

| Resource        | Used   | Available | Utilization |
| --------------- | ------ | --------- | ----------- |
| Slices          | ~1,090 | 1,430     | ~76%        |
| Slice LUTs      | ~3,500 | 5,720     | ~61%        |
| Slice Registers | ~1,100 | 11,440    | ~10%        |
| Block RAM       | 1      | 32        | ~3%         |
| IOBs            | ~50    | 102       | ~49%        |

> Resource usage reduced by limiting MAX_BALLS=8 and PATH_POINTS=32.

### Altera DE0-CV (Cyclone V)

| Resource    | Estimated | Available | % Used |
| ----------- | --------- | --------- | ------ |
| ALMs        | 1,500     | 18,480    | 8%     |
| Registers   | 1,500     | 73,920    | 2%     |
| Memory Bits | 8,192     | 1,677,312 | <1%    |
| DSP Blocks  | 2         | 66        | 3%     |

---

## Implemented Features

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

## Known Limitations

1. **Path Complexity**: Fixed 512-point path (not smooth curves)
2. **Ball Rendering**: Simplified circle (square approximation)
3. **Color Depth**: 12-bit color (not full 24-bit)
4. **Chain Length**: Maximum 64 balls
5. **Single Player**: No multiplayer support

---

## Documentation

| Document                                                          | Description                          |
| ----------------------------------------------------------------- | ------------------------------------ |
| [USER_GUIDE.md](docs/USER_GUIDE.md)                               | Complete hardware setup instructions |
| [ISE_COMPATIBILITY.md](docs/ISE_COMPATIBILITY.md)                 | Xilinx ISE 14.7 specific guide       |
| [REQUIREMENTS_VERIFICATION.md](docs/REQUIREMENTS_VERIFICATION.md) | Requirements compliance checklist    |

---

## Submission

Package the project as:

```
CADProject_Name1_Name2.zip
```

Upload to: https://www.dropbox.com/request/3knDRN3iOOxdTWABo7Nh

**Deadline:** January 26, 2025 (6 Bahman)

---

## Team

**Instructor:** Mehdi Aminian  
**TAs:** Ahmadreza Hosseini, Mohammad Eisazadeh, Behraz Fereshteh Saniee, Mahak Mohammadi, Pourya Nobakht

---

## License

This project is for educational purposes at the University of Guilan.
