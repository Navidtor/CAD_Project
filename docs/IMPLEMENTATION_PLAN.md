# Butterfly Escape - Implementation Plan

## Project Status: ✅ COMPLETE

**University of Guilan - Computer Engineering Department**  
**CAD Final Project - Fall 2025**

---

## Project Summary

| Attribute | Value |
|-----------|-------|
| Game Name | Butterfly Escape |
| Language | VHDL (VHDL-93 compatible) |
| Target Boards | Altera DE0-CV, Xilinx Spartan-6 |
| Total Lines of Code | 3,462 |
| Number of Modules | 15 |
| Completion | 100% |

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

## Implementation Phases

### Phase 1: Foundation ✅ COMPLETE
| Task | Status | Files |
|------|--------|-------|
| Package definitions | ✅ | `butterfly_escape_pkg.vhd` |
| Top-level entity | ✅ | `butterfly_escape_top.vhd` |
| Clock divider | ✅ | `clock_divider.vhd` |
| LFSR random generator | ✅ | `lfsr_random.vhd` |

### Phase 2: Graphics ✅ COMPLETE
| Task | Status | Files |
|------|--------|-------|
| VGA timing (640x480@60Hz) | ✅ | `vga_controller.vhd` |
| Pixel rendering pipeline | ✅ | `pixel_renderer.vhd` |
| Ball sprite rendering | ✅ | Integrated in pixel_renderer |
| Path visualization | ✅ | Integrated in pixel_renderer |

### Phase 3: Game Logic ✅ COMPLETE
| Task | Status | Files |
|------|--------|-------|
| Path generation (512 points) | ✅ | `path_generator.vhd` |
| Ball chain management | ✅ | `ball_chain.vhd` |
| Shooter control | ✅ | `shooter.vhd` |
| Collision detection | ✅ | `collision_detector.vhd` |

### Phase 4: Game Mechanics ✅ COMPLETE
| Task | Status | Files |
|------|--------|-------|
| Ball insertion logic | ✅ | `ball_chain.vhd` |
| 3+ match detection | ✅ | `match_remover.vhd` |
| Chain compression | ✅ | `ball_chain.vhd` |
| Score tracking | ✅ | `game_controller.vhd` |

### Phase 5: User Interface ✅ COMPLETE
| Task | Status | Files |
|------|--------|-------|
| Button debouncing | ✅ | `button_debouncer.vhd` |
| Input processing | ✅ | `input_controller.vhd` |
| 7-segment display | ✅ | `game_controller.vhd` |
| Game state machine | ✅ | `game_controller.vhd` |

### Phase 6: Optional Features ✅ COMPLETE
| Task | Status | Files |
|------|--------|-------|
| Explosion ball | ✅ | `ball_chain.vhd`, `shooter.vhd` |
| Pierce ball | ✅ | `ball_chain.vhd`, `shooter.vhd` |
| Random path generation | ✅ | `path_generator.vhd` |

### Phase 7: Testing & Optimization ✅ COMPLETE
| Task | Status | Files |
|------|--------|-------|
| Testbench creation | ✅ | `tb_butterfly_escape.vhd` |
| ISE 14.7 compatibility | ✅ | All files updated |
| VHDL-93 compliance | ✅ | All files verified |

---

## Module Descriptions

### Core Modules

| Module | Lines | Description |
|--------|-------|-------------|
| `butterfly_escape_pkg.vhd` | 317 | Constants, types, utility functions |
| `butterfly_escape_top.vhd` | 445 | Top-level entity, component instantiation |

### Graphics Modules

| Module | Lines | Description |
|--------|-------|-------------|
| `vga_controller.vhd` | 149 | VGA timing generation (800x525 total) |
| `pixel_renderer.vhd` | 294 | Pixel color computation pipeline |

### Game Logic Modules

| Module | Lines | Description |
|--------|-------|-------------|
| `path_generator.vhd` | 255 | 512-point closed curve path |
| `ball_chain.vhd` | 313 | Chain management, spawn, compress |
| `shooter.vhd` | 325 | Angle control, firing, special balls |
| `collision_detector.vhd` | 164 | Flying ball vs chain collision |
| `match_remover.vhd` | 259 | 3+ same-color detection/removal |
| `game_controller.vhd` | 241 | Game states, scoring, display |

### Input Modules

| Module | Lines | Description |
|--------|-------|-------------|
| `button_debouncer.vhd` | 141 | Mechanical button debouncing |
| `input_controller.vhd` | 141 | Button/switch processing |

### Utility Modules

| Module | Lines | Description |
|--------|-------|-------------|
| `lfsr_random.vhd` | 76 | 32-bit LFSR pseudo-random generator |
| `clock_divider.vhd` | 134 | Clock enable generation |

---

## State Machine Diagrams

### Game Controller State Machine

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

### Ball Chain State Machine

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

## Timing Analysis

### VGA Timing (640x480 @ 60Hz)

| Parameter | Value | Calculation |
|-----------|-------|-------------|
| Pixel Clock | 25.175 MHz | Standard VGA |
| H Display | 640 pixels | Active video |
| H Front Porch | 16 pixels | |
| H Sync | 96 pixels | Active low |
| H Back Porch | 48 pixels | |
| H Total | 800 pixels | 31.778 kHz line rate |
| V Display | 480 lines | Active video |
| V Front Porch | 10 lines | |
| V Sync | 2 lines | Active low |
| V Back Porch | 33 lines | |
| V Total | 525 lines | 60.317 Hz refresh |

### Game Timing

| Event | Frequency | Period |
|-------|-----------|--------|
| Frame Update | 60 Hz | 16.67 ms |
| Ball Spawn | 1 Hz | 1000 ms |
| Chain Movement | 60 Hz | 16.67 ms |
| Button Debounce | - | 10 ms |

---

## Resource Utilization Estimates

### Altera DE0-CV (Cyclone V)

| Resource | Estimated | Available | % Used |
|----------|-----------|-----------|--------|
| ALMs | 1,500 | 18,480 | 8% |
| Registers | 1,500 | 73,920 | 2% |
| Memory Bits | 8,192 | 1,677,312 | <1% |
| DSP Blocks | 2 | 66 | 3% |

### Xilinx Spartan-6 (XC6SLX9)

| Resource | Estimated | Available | % Used |
|----------|-----------|-----------|--------|
| Slices | 800 | 1,430 | 56% |
| LUTs | 2,500 | 5,720 | 44% |
| Registers | 1,500 | 11,440 | 13% |
| Block RAM | 2 | 32 | 6% |

---

## Known Limitations

1. **Path Complexity**: Fixed 512-point path (not smooth curves)
2. **Ball Rendering**: Simplified circle (square approximation)
3. **Color Depth**: 12-bit color (not full 24-bit)
4. **Chain Length**: Maximum 64 balls
5. **Single Player**: No multiplayer support

---

## Future Improvements (Not Implemented)

- [ ] Smooth bezier curve paths
- [ ] Anti-aliased ball sprites
- [ ] Sound effects (PWM audio)
- [ ] High score persistence (EEPROM)
- [ ] Multiple difficulty levels
- [ ] Chain reaction animations

---

## Files Summary

| Category | Count | Total Lines |
|----------|-------|-------------|
| Core | 2 | 762 |
| Graphics | 2 | 443 |
| Game Logic | 6 | 1,557 |
| Input | 2 | 282 |
| Utilities | 2 | 210 |
| Testbench | 1 | 211 |
| **Total** | **15** | **3,465** |

---

## Compliance Summary

| Requirement | Status |
|-------------|--------|
| VHDL-93 Compatible | ✅ |
| ISE 14.7 Compatible | ✅ |
| Quartus Compatible | ✅ |
| All Mandatory Features | ✅ |
| All Optional Features | ✅ |
| Testbench Included | ✅ |

---

**Implementation Complete: December 2024**
