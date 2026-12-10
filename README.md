# Till Time Reset

A hardware-driven 2D game implemented in **Verilog HDL** on the **Digilent Nexys A7-100T (Artix-7)** FPGA board with **640×480 @ 60 Hz VGA** output. *Till Time Reset* combines a visual-novel narrative (inspired by *Saint Spell*) with cooperative time-loop grid puzzles (inspired by *UnLoop VR*) and a real-time final boss battle.

Developed for **CPE222 Digital Electronics and Logic Design**, Department of Computer Engineering, Faculty of Engineering, King Mongkut's University of Technology Thonburi (KMUTT), Academic Year 2569 B.E. (2026).

---

## Table of Contents
- [Gameplay Overview](#gameplay-overview)
- [Hardware & Software Requirements](#hardware--software-requirements)
- [Controls & Board I/O](#controls--board-io)
- [System Architecture & Verilog Modules](#system-architecture--verilog-modules)
- [FPGA Implementation & Resource Utilization](#fpga-implementation--resource-utilization)
- [How to Build & Run (Vivado)](#how-to-build--run-vivado)
- [Demo Video & Repository](#demo-video--repository)
- [Team Members](#team-members)

---

## Gameplay Overview

1. **Title Screen, Cutscenes & Ending Sequence:**
   - Uses dedicated artwork ROMs (`art_rom`, `scene_img_rom`, `s1_rom`, and `shy_rom` with `title_art.mem` and `s1.mem`–`s6.mem`) alongside `170×230` character portraits and an `8×8` bitmap dialogue overlay to display the title screen and story cutscenes between stages.
   - Features interactive story choices between stages controlled using only two switches: `SW[1]` toggles between Choice 1 and Choice 2, and `SW[0]` confirms the selection and advances dialogue.
   - Concludes with an **11-line betrayal/rejection epilogue** (`s2.mem`) followed by **4 epilogue illustrations** (`s3.mem`–`s6.mem`, 3 seconds each) before finishing on a black screen displaying a large **"THE END"** banner.

2. **Time-Loop Puzzle Stages (`Levels 1–3` on a `20 × 13` Grid):**
   - Each puzzle round gives the player **60 seconds** (100 game ticks) and **3 stage lives** to reach the goal tile.
   - **Randomized Map Layouts:** For Levels 1–3, a continuously running 16-bit LFSR hardware randomizer (`rng_lfsr`) selects from **16 verified map variations per level** (48 unique room layouts total) whenever a new game starts, when advancing to the next level, or when restarting the stage with `SW[4]`.
   - Every movement step is recorded in sequential memory (`mem[0:511]`). When the 60-second timer expires or `BTNC` is pressed, 1 life is consumed and up to **three past runs (`g0`, `g1`, `g2`)** replay simultaneously as blue-shifted ghosts to hold down floor switches (`A`, `B`) and unlock laser gates (`a`, `b`).
   - **Stage Progression & Laser Gate Rules:**
     - **Level 1 (Flower):** Features **1 floor switch (`A`)** and **1 laser gate (`a`)**. Holding `A` unlocks `a`.
     - **Level 2 (Diamond) & Level 3 (Rescue):** Feature **2 floor switches (`A`, `B`)** and **2 laser gates (`a`, `b`)**, where stepping on Switch `B` latches the second laser gate open for the round.
     - **Instant Game Over Hazard:** Attempting to walk into an active (closed) laser gate triggers `laser_hit` and results in an immediate **Game Over**.

3. **Final Boss Arena:**
   - After clearing Level 3 and the pre-boss confrontation cutscene, the game transitions into an open `20 × 13` arena against the `96×64` **Glitch Monster (67 HP)** and a separate **heart-shaped Boss Attack** hazard.
   - **Boss AI & Hazards:** The boss uses a 2D flee AI to evade the player horizontally and vertically (moving faster when Boss HP drops below `30`, `25`, and `20`) without dealing contact damage. Meanwhile, the heart-shaped Boss Attack chases the player independently and deducts 1 of the player's **3 lives** on contact.
   - **Combat & Knockback:** Move within close strike range of the boss center (`|px - (bx + 1)| <= 2` and `|py - by| <= 2`) and toggle `SW[15]` to deliver **"Bold Confession"** strikes (**10 damage per hit**, requiring **7 hits** to defeat). Each successful strike flashes the boss white and knocks the player back **2 tiles**.

---

## Hardware & Software Requirements

### Hardware
- **FPGA Board:** Digilent Nexys A7-100T (AMD/Xilinx Artix-7 `xc7a100tcsg324-1`)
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
| **Directional Buttons** | `BTNU`, `BTND`, `BTNL`, `BTNR` | Move player Up, Down, Left, or Right across the `20 × 13` grid / arena |
| **Center Button** | `BTNC` | End current 60-second puzzle round early and spawn a replay ghost |
| **Start / Advance / Confirm** | `SW[0]` | Start/skip title screen, advance dialogue lines, and confirm dialogue choices |
| **Choice Toggle Switch** | `SW[1]` | Toggle between Choice 1 and Choice 2 during choice dialogue prompts |
| **Reset Switch** | `SW[4]` | Reset current puzzle level (picks a new random map variation) or restart boss battle |
| **Slow-Motion Switch** | `SW[7]` | Engage slow-motion mode (changes frames-per-tick divider `fpt` from `24` to `56`) |
| **Attack Switch** | `SW[15]` | Deliver a close-range *"Bold Confession"* strike during the boss fight (10 dmg/hit) |
| **System Reset** | `CPU_RESETN` | Active-low global reset back to the Title/Intro screen |

### On-Board Peripherals
- **VGA Output (`VGA_R[3:0]`, `VGA_G[3:0]`, `VGA_B[3:0]`, `VGA_HS`, `VGA_VS`):** Drives a 12-bit R-2R resistor-ladder DAC for `640 × 480 @ 60 Hz` video featuring a top HUD status bar (`y < 72` px) and a `20 × 13` playable tile grid.
- **8-Digit 7-Segment Display (`CA–CG`, `AN[7:0]`):** Displays the live `60` to `00` second countdown during puzzle stages, switches automatically to display remaining Boss HP (`67` down to `00`) during the boss fight, and shows `00` on Game Over.
- **4-Track PWM Audio & Microphone (`AUD_PWM`, `AUD_SD`, `MIC_CLK`, `MIC_DATA`, `LED[15:0]`):** Powered by `bgm_player.v` at `100 MHz` (~97.6 kHz ultrasonic PWM DAC), synthesizing a 4-channel, 64-step chiptune soundtrack across four game phases (**Title/Intro**, **Puzzle**, **Boss Fight with drum pulses**, and **Betrayal Outro**). The PDM microphone illuminates `LED[15]` upon detecting ambient sound, while `LED[14:0]` show live system status flags.

---

## System Architecture & Verilog Modules

Till-Time-Reset/
├── Sources/
│   ├── Verilog/
│   │   ├── echo_nexys_top.v      # Top-level board wrapper: 100->25 MHz clock (BUFG), 10 ms debouncer, 3-lives, 7-seg, VGA, audio & PDM mic
│   │   ├── tt_um_vga_example.v   # 640x480 @ 60 Hz VGA sync, tick_en divider (normal/slow-mo), input latching & outro slideshow FSM
│   │   ├── bgm_player.v          # 4-channel, 64-step ultrasonic PWM chiptune synthesizer (Intro, Puzzle, Boss Battle, Outro)
│   │   ├── echo_core.v           # Main game FSM, pure-hold switch/laser collision, 16-bit LFSR map randomizer & 3-ghost replay (mem[0:511])
│   │   ├── boss_core.v           # Real-time 2D boss flee AI, chasing heart hazard, 67-HP close-range hit-flash & 2-tile knockback
│   │   ├── echo_level_rom.v      # 48 verified 20x13 ASCII map templates (16 randomized maps/level for Levels 1-3 + Level 4 Boss Arena)
│   │   ├── echo_level_info.v     # Start (S), pure-hold switch (A, B) & goal (G) coordinates for all 48 map variations
│   │   ├── echo_render.v         # Real-time pixel priority compositor (HUD/UI > Boss > Player > Ghosts > Heart Hazard > Items/Walls > Floor)
│   │   ├── text_overlay.v        # Scalable 8x8 ASCII bitmap font engine (SCALE 1..8 for left-aligned dialogue, choices, Game Over & THE END)
│   │   ├── art_rom.v             # Intro & story cherry-tree background ROM (intro_art.mem, 320x240 scaled 2x)
│   │   ├── scene_img_rom.v       # Full-screen 320x240 cutscene artwork ROM (title_art.mem, s1.mem - s6.mem)
│   │   ├── portrait_rom.v        # Heroine facial expression ROM (170x230 px: face1_art - face3_art & blushing shy1 - shy2)
│   │   ├── sprite_rom.v          # 4-frame 32x32 player walk sprite ROM (reused for 3 replay ghosts via blue RGB channel shift)
│   │   ├── boss_rom.v            # Single 96x64 (3x2 tile) final boss sprite ROM (boss_sprite.mem)
│   │   ├── goal_rom.v            # Stage goal sprite ROMs (Level 1 Flower, Level 2 Diamond, Level 3 2-frame Animated Heroine)
│   │   ├── hold_laser_rom.v      # Pure-hold floor switch (hold_button_rom) and laser gate (laser_door_rom) 32x32 ROMs
│   │   ├── wall_rom.v            # Level-themed 32x32 wall tile ROMs (Levels 1-3 & Boss Arena)
│   │   ├── floor_rom.v           # Level-themed 32x32 floor tile ROMs (Levels 1-3 & Boss Arena)
│   │   ├── life_face_rom.v       # 20x20 HUD active/lost life face icon ROM (scaled 2x to 40x40 px)
│   │   ├── s1_rom.v              # Standalone pre-Level 3 confrontation scene ROM module
│   │   └── shy_rom.v             # Standalone shy expression ROM module
│   │
│   └── memory/
│       ├── title_art.mem         # Title screen full-screen pixel art (320x240 RGB222)
│       ├── intro_art.mem         # Pink cherry-tree dialogue background (320x240 RGB222)
│       ├── s1.mem - s6.mem       # Villain confrontation (s1) & post-boss twist epilogue sequence (s2 - s6)
│       ├── face1_art.mem         # Heroine normal portrait expression 1
│       ├── face2_art.mem         # Heroine normal portrait expression 2
│       ├── face3_art.mem         # Heroine normal portrait expression 3
│       ├── shy1.mem, shy2.mem    # Heroine blushing/shy portrait expressions (triggered on romantic Choice 2)
│       ├── player_sprite.mem     # 4-frame 32x32 player & ghost walking animation data
│       ├── boss_sprite.mem       # 96x64 final boss pixel-art sprite data
│       ├── life_normal.mem       # Active player life face HUD icon (20x20)
│       ├── life_lost.mem         # Lost player life face HUD & Game Over icon (20x20)
│       ├── goal_flower.mem       # Level 1 bouquet goal sprite (32x32)
│       ├── goal_diamoad.mem      # Level 2 diamond goal sprite (32x32)
│       ├── goal_girl1.mem        # Level 3 animated heroine goal frame 1 (32x32)
│       ├── goal_girl2.mem        # Level 3 animated heroine goal frame 2 (32x32)
│       ├── hold_button.mem       # Floor hold-switch tile sprite (32x32)
│       ├── laser_door.mem        # Locked energy laser gate sprite (32x32)
│       ├── wall_art.mem          # Level 1 / default 32x32 wall texture
│       ├── wall2_32x32.mem       # Level 2 32x32 wall texture
│       ├── wall3_32x32.mem       # Level 3 32x32 wall texture
│       ├── floor_art.mem         # Level 1 / default 32x32 floor texture
│       ├── floor2_32x32.mem      # Level 2 32x32 floor texture
│       └── floor3_32x32.mem      # Level 3 32x32 floor texture
│
├── constraint/
│   └── nexys_a7.xdc              # Digilent Nexys A7-100T master XDC pin constraints (100 MHz clk, buttons, switches, VGA, 7-seg, audio, mic, LEDs)
│
└── README.md                     # Project documentation, controls, and hardware setup guide

---

## How to Build & Run (Vivado)

1. **Clone the repository:**

   Clone the repository using Terminal:

   ```bash
   git clone https://github.com/salsabilafitriak/Till-Time-Reset.git
   ```
2. **Create a Vivado Project:**
   Open AMD/Xilinx Vivado® 2024.2 and create a new RTL Project.
   Select the Digilent Nexys A7-100T board (FPGA Part: `xc7a100tcsg324-1`).
3. **Add Design Sources & Constraints:**
   Add all `.v` and `.mem` files from `sources/` as Design Sources.
   Add `nexys_a7.xdc` as the Constraints file.
   Set `echo_nexys_top` as the Top-Level Module.
4. **Synthesize, Implement & Program the FPGA:**
   Click Run Synthesis, followed by Run Implementation, and then Generate Bitstream.
   Connect the Nexys A7-100T board to your PC via Micro-USB (JTAG) and connect a 60 Hz VGA monitor to the DE-15 VGA port.
   Open Hardware Manager > Open Target > Auto Connect, then click Program Device using the generated `.bit` file.

---

## Team Members

| Student ID | Name | Role & Contributions |
| :--- | :--- | :--- |
| 68070503494 | Salsabila Fitria Khairizahrah | Game Core & Logic: `echo_core.v`, FSM transitions, movement/laser collision checks, 60-second round timing, and boss attack integration |
| 68070503437 | Plaisilinee Chaipimpa | Story Intro & Graphics: Title and prologue screens, dialogue cutscenes, custom pixel-art tiles, and sprites (Player, Ghosts, Boss, HUD) |
| 68070503468 | Thae Htape Htar San | Top-Level & Rendering Pipeline: Game-to-display integration, VGA synchronization timing (`tt_um_vga_example.v`), button latching, ending cutscene control, and pixel rendering |
| 68070503418 | Thitirath Chamroentaweesup | Boss Core & Level Design: `boss_core.v` (boss flee AI, chasing enemy hazard, hit detection) and puzzle map layouts across levels |
| 68070503428 | Teerada Plakkrathok | Testing & Submission: Hardware verification on the Nexys A7-100T board, final project report compilation, and demonstration video recording |
