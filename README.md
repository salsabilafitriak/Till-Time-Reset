# Till Time Reset — FPGA Time-Loop Puzzle & Action Game

A hardware-driven 2D game implemented in **Verilog HDL** on the **Digilent Nexys A7-100T (Artix-7)** FPGA board with **640×480 @ 60 Hz VGA** output. *Till Time Reset* combines a visual-novel narrative (inspired by *Saint Spell*) with cooperative time-loop grid puzzles (inspired by *UnLoop VR*) and a real-time final boss battle.

Developed for **CPE222 Digital Electronics and Logic Design**, Department of Computer Engineering, Faculty of Engineering, King Mongkut's University of Technology Thonburi (KMUTT), Academic Year 2569 B.E. (2026).

---

## Table of Contents
- [Gameplay Overview](#gameplay-overview)
- [Hardware & Software Requirements](#hardware--software-requirements)
- [Controls & Board I/O](#controls--board-io)
- [System Architecture & Verilog Modules](#system-architecture--verilog-modules)
- [How to Build & Run (Vivado)](#how-to-build--run-vivado)
- [Team Members](#team-members)

---

## Gameplay Overview

1. **Prologue & Branching Dialogue (`scene_id = 0, 2, 4, 5, 6`):**
   - Opens with a cherry-tree cutscene and custom 170×230 pixel character portraits with an 8×8 bitmap dialogue overlay.
   - Features interactive story choices between stages using hardware slide switches (`SW[0]`, `SW[1]`, and `SW[2]`).

2. **Time-Loop Puzzle Stages (`Levels 1–3` on a `20 × 13` Grid):**
   - Each puzzle round gives the player **60 seconds** (100 game ticks) to reach the goal tile (`G`).
   - Every movement step is recorded in sequential memory (`mem[0:511]`). When time runs out or `BTNC` is pressed, up to **three past runs (`g0`, `g1`, `g2`)** replay simultaneously as color-shifted ghosts to hold down floor switches (`A`, `B`) and unlock laser gates (`a`, `b`, `c`).
   - **Stage Progression:**
     - **Level 1 (Flower):** Introduces Switch `A` and Door `a`.
     - **Level 2 (Diamond):** Introduces Switch `B` and Door `b`.
     - **Level 3 (Rescue):** Requires holding both `A` and `B` simultaneously to open dual-switch Door `c`.

3. **Final Boss Arena (`game_state = 2`, `map_level = 3`):**
   - After clearing Level 3 and the pre-boss cutscene, the game transitions into an open arena against the Glitch Monster.
   - The player must dodge incoming hazards while moving within close range (`px` within `bx ± 1`, `py` at `by` or `by + 1`) and toggling `SW[15]` to deliver *"Bold Confession"* strikes until Boss HP reaches zero.

---

## Hardware & Software Requirements

### Hardware
- **FPGA Board:** Digilent Nexys A7-100T (AMD/Xilinx Artix-7 `XC7A100T`)
- **Display:** 60 Hz VGA Monitor (tested on Dell E2014H at `640 × 480`)
- **Cables:** 15-pin DE-15 VGA Cable & Micro-USB JTAG Programming Cable

### Software & Toolchain
- **AMD/Xilinx Vivado® 2024.2 Design Suite** (Verilog synthesis, implementation, bitstream generation, and hardware programming)
- **Pixel Studio** (Custom pixel-art sprites, tiles, and character portraits)
- **Python 3.13 + Pillow** (Converts `.png` artwork into `.mem` hex ROM initialization files)

---

## Controls & Board I/O

### Player Controls
| Input | Pin / Control | Function |
| :--- | :--- | :--- |
| **Directional Buttons** | `BTNU`, `BTND`, `BTNL`, `BTNR` | Move player Up, Down, Left, or Right (1 tile per tick) |
| **Center Button** | `BTNC` | End current 60-second puzzle round early and spawn a replay ghost |
| **Start / Advance Switch** | `SW[0]` | Start/skip title screen and advance standard dialogue lines (masked during choices) |
| **Choice Toggle Switch** | `SW[1]` | Toggle between Choice 1 and Choice 2 during choice dialogue prompts |
| **Choice Confirm Switch** | `SW[2]` | Confirm chosen dialogue option and advance to the next line |
| **Reset Switch** | `SW[4]` | Reset the current puzzle level (clears ghosts) or restart the boss battle |
| **Slow-Motion Switch** | `SW[7]` | Engage slow-motion mode (changes frames-per-tick divisor `fpt` from `24` to `56`) |
| **Attack Switch** | `SW[15]` | Deliver a close-range *"Bold Confession"* strike during the boss fight |
| **System Reset** | `CPU_RESETN` | Active-low global reset back to the Title/Intro screen |

### On-Board Peripherals
- **VGA Output (`VGA_R[3:0]`, `VGA_G[3:0]`, `VGA_B[3:0]`, `VGA_HS`, `VGA_VS`):** Drives a 12-bit R-2R resistor-ladder DAC for `640 × 480 @ 60 Hz` video (`20 × 15` grid of `32 × 32` px tiles, with a 64 px top HUD bar).
- **8-Digit 7-Segment Display (`CA–CG`, `AN[7:0]`):** Displays the live `60` to `00` second round countdown in puzzle stages and remaining Boss HP (`b` + HP value) during the boss fight.
- **Audio & Microphone (`AUD_PWM`, `MIC_CLK`, `LED[15]`):** Outputs a 16-note looping chiptune melody (faster tempo in boss mode) plus button SFX, and lights `LED[15]` upon detecting ambient sound via the PDM microphone.

---

## System Architecture & Verilog Modules

```text
Till-Time-Reset/
├── sources/
│   ├── echo_nexys_top.v       # Top-level wrapper: 100->25 MHz clock divider, 10 ms button debouncer, VGA/7-seg/audio I/O
│   ├── tt_um_vga_example.v    # 640x480 @ 60 Hz VGA sync generator, tick_en divider (fpt), and button edge latching
│   ├── echo_core.v            # Main game FSM (game_state, scene_id, level), collision logic, and 3-ghost replay memory
│   ├── boss_core.v            # Final boss patrol movement, hazard logic, and close-range strike detection
│   ├── echo_level_rom.v       # Combinational ASCII map layouts (20x13) for Levels 1–3 and Boss Arena
│   ├── echo_level_info.v      # Start, switch, door, and goal coordinates per stage
│   ├── echo_render.v          # Real-time pixel priority renderer (UI/Text > Player > Ghosts > Boss > Items/Walls > Floor)
│   ├── text_overlay.v         # 8x8 bitmap font renderer for dialogue boxes and banners
│   ├── art_rom.v              # Intro cherry-tree background ROM (introfix.mem)
│   ├── portrait_rom.v         # Heroine expression portraits ROM (170x230 px)
│   ├── sprite_rom.v           # 4-frame 32x32 player sprite ROM (reused for ghosts via rotated RGB channels)
│   ├── boss_rom.v             # 96x64 (3x2 tile) Glitch Monster boss sprite ROM
│   ├── wall_rom.v             # 32x32 wall tile ROM
│   ├── floor_rom.v            # 32x32 floor tile ROM
│   ├── goal_rom.v             # Stage goal sprites (Flower, Diamond, Animated Heroine)
│   ├── hold_laser_rom.v       # Floor button (hold_button_rom) and energy gate (laser_door_rom) ROMs
│   ├── life_face_rom.v        # 20x20 HUD life/ghost icon ROM
│   ├── *.mem                  # Hex pixel memory initialization files ($readmemh)
│   └── nexys_a7.xdc           # Nexys A7-100T pin constraints file
└── tb_echo_core.v             # Simulation testbench for core game logic
```

---

## How to Build & Run (Vivado)

1. **Clone the repository:**
   ```bash
   git clone [https://github.com/salsabilafitriak/Till-Time-Reset.git](https://github.com/salsabilafitriak/Till-Time-Reset.git)
   ```

2. **Create a Vivado Project:**
   - Open **AMD/Xilinx Vivado® 2024.2** and create a new **RTL Project**.
   - Select the **Digilent Nexys A7-100T** board (FPGA Part: `xc7a100tcsg324-1`).

3. **Add Design Sources & Constraints:**
   - Add all `.v` and `.mem` files from `sources/` as **Design Sources**.
   - Add `nexys_a7.xdc` as the **Constraints** file.
   - Set `echo_nexys_top` as the **Top-Level Module**.

4. **Synthesize, Implement & Program the FPGA:**
   - Click **Run Synthesis**, followed by **Run Implementation**, and then **Generate Bitstream**.
   - Connect the Nexys A7-100T board to your PC via Micro-USB (JTAG) and connect a 60 Hz VGA monitor to the DE-15 VGA port.
   - Open **Hardware Manager** > **Open Target** > **Auto Connect**, then click **Program Device** using the generated `.bit` file.

---

## Team Members

| Student ID | Name | Role & Contributions |
| :--- | :--- | :--- |
| `68070503418` | **Thitirath Chamroentaweesup** | Boss Core (`boss_core.v`) action mechanics, hit detection, and level map layouts |
| `68070503428` | **Teerada Plakkrathok** | Simulation testbench (`tb_echo_core.v`), final report compilation, and demo video |
| `68070503437` | **Plaisilinee Chaipimpa** | Prologue intro screen, custom pixel-art sprites/tiles, and `echo_level_rom.v` |
| `68070503468` | **Thae Htape Htar San** | Top-level VGA synchronization (`tt_um_vga_example.v`), button latching, and rendering MUX |
| `68070503494` | **Salsabila Fitria Khairizahrah** | Game core (`echo_core.v`), FSM transitions, 60-second timer, and boss attack integration |
