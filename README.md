# Till Time Reset

A hardware-driven 2D game implemented in **Verilog HDL** on the **Digilent Nexys A7-100T (Artix-7)** FPGA board with **640×480 @ 60 Hz VGA** output. *Till Time Reset* combines a visual-novel narrative (inspired by *Saint Spell*) with cooperative time-loop grid puzzles (inspired by *UnLoop VR*) and a real-time final boss battle.

Developed for **CPE222 Digital Electronics and Logic Design**, Department of Computer Engineering, Faculty of Engineering, King Mongkut's University of Technology Thonburi (KMUTT), Academic Year 2569 B.E. (2026).

---

## Table of Contents
- [Gameplay Overview](#gameplay-overview)
- [Hardware & Software Requirements](#hardware--software-requirements)
- [Controls & Board I/O](#controls--board-io)
- [System Architecture & Repository Structure](#system-architecture--repository-structure)
- [How to Build & Run (Vivado)](#how-to-build--run-vivado)
- [Hardware Demonstration Video](#hardware-demonstration-video)
- [Team Members](#team-members)

---

## Gameplay Overview

1. **Title Screen, Cutscenes & Ending Sequence:**
   - Uses dedicated artwork ROMs (`art_rom` and `scene_img_rom` loading `title_art.mem`, `intro_art.mem`, and `s1.mem`–`s6.mem`) alongside `170×230` character portraits (`portrait_rom` with normal and blushing/shy expressions) and a left-aligned `8×8` bitmap dialogue overlay to display the title screen and story cutscenes between stages.
   - Features interactive story choices after Levels 1 and 2 controlled using two switches: `SW[1]` toggles between Choice 1 and Choice 2, and `SW[0]` confirms the selection and advances dialogue.
   - Concludes with an **11-line betrayal/rejection epilogue** (`s2.mem`) followed by **4 automatic epilogue illustrations** (`s3.mem`–`s6.mem`, 3 seconds each or skippable via `SW[0]`) before finishing on a black screen displaying a large **"THE END"** banner (`SCALE=8`), where toggling `SW[0]` returns cleanly to the Title Screen.

2. **Time-Loop Puzzle Stages (`Levels 1–3` on a `20 × 13` Grid):**
   - Each puzzle round gives the player **60 seconds** (100 game ticks) and **3 stage lives** to reach the goal tile.
   - **Randomized Map Layouts:** For Levels 1–3, a continuously running 16-bit LFSR hardware randomizer (`rng_lfsr`) selects from **16 verified map variations per level** (48 unique room layouts = 4,096 run combinations) whenever entering a stage or restarting with `SW[4]`, guaranteeing fully connected walls and fixed start/goal zones.
   - Every movement step is recorded in sequential memory (`mem[0:511]`). When the 60-second timer expires or `BTNC` is pressed, 1 life is consumed and past runs (`g0`, `g1`, `g2`) replay simultaneously as blue-shifted ghosts to hold down floor switches (`A`, `B`) and unlock laser gates (`a`, `b`).
   - **Stage Progression & Pure-Hold Laser Gate Rules:**
     - **Level 1 (Flower):** Features **1 pure-hold floor switch (`A`)** and **1 laser gate (`a`)**. Holding `A` unlocks `a`.
     - **Level 2 (Diamond) & Level 3 (Rescue):** Feature **2 pure-hold floor switches (`A`, `B`)** and **2 laser gates (`a`, `b`)**. Each laser gate remains open **only while** the live player or an active replay ghost is standing on its matching switch, and re-locks immediately when released.
     - **Instant Game Over Hazard:** Attempting to walk into an active (closed) laser gate triggers `laser_hit` and results in an immediate **Game Over**.

3. **Final Boss Arena:**
   - After clearing Level 3 and the pre-boss confrontation cutscene (`s1.mem`), the game transitions into an open `20 × 13` arena against the single `96×64` **Final Boss (67 HP)** and a separate **heart-shaped Boss Attack** hazard.
   - **Boss AI & Hazards:** The boss uses a 2D flee AI to evade the player horizontally and vertically (moving faster when Boss HP drops to `30` or below, and turning the HP bar red in rage mode at `25` HP or below) without dealing direct contact damage. Meanwhile, the heart-shaped Boss Attack chases the player independently and deducts 1 of the player's **3 lives** on contact.
   - **Combat & Knockback:** Move within close strike range of the boss center (`|px - (bx + 1)| <= 2` and `|py - by| <= 2`) and toggle `SW[15]` to deliver **"Bold Confession"** strikes (**10 damage per hit**, requiring **7 hits** to defeat). The boss flashes white **only** when an in-range strike lands and deducts HP, pushing the player back **2 tiles**.

---

## Hardware & Software Requirements

### Hardware
- **FPGA Board:** Digilent Nexys A7-100T (AMD/Xilinx Artix-7 `xc7a100tcsg324-1`)
- **Display:** 60 Hz VGA Monitor (tested on Dell E2014H at `640 × 480`)
- **Audio (Optional):** Headphones or external speaker connected to the 3.5 mm mono `AUDIO OUT` jack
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
| **Center Button** | `BTNC` | End current 60-second puzzle round early (-1 life) and spawn a replay ghost |
| **Start / Advance / Confirm** | `SW[0]` | Start title screen, advance dialogue/epilogue, confirm choices, or return from `"THE END"` |
| **Choice Toggle Switch** | `SW[1]` | Toggle between Choice 1 and Choice 2 during choice dialogue prompts |
| **Reset Switch** | `SW[4]` | Restart current puzzle level (picks a new random map variation) or reset boss battle |
| **Slow-Motion Switch** | `SW[7]` | Engage slow-motion mode (changes frames-per-tick divider `fpt` from `24` to `56`) |
| **Attack Switch** | `SW[15]` | Deliver a close-range *"Bold Confession"* strike during the boss fight (10 dmg/hit) |
| **System Reset** | `CPU_RESETN` | Active-low global hardware reset back to the Title Screen |

### On-Board Peripherals
- **VGA Output (`VGA_R[3:0]`, `VGA_G[3:0]`, `VGA_B[3:0]`, `VGA_HS`, `VGA_VS`):** Drives a 12-bit resistor-ladder DAC for `640 × 480 @ 60 Hz` video featuring a top HUD status bar (`y < 72` px) and a `20 × 13` playable tile grid.
- **7-Segment Display (`CA–CG`, `AN[1:0]`):** Multiplexes the rightmost two digits to show the live `60` to `00` second decimal countdown during puzzle stages, switches automatically to display remaining numeric Boss HP (`67` down to `00`) during the boss fight, and shows `00` on Game Over.
- **4-Channel Chiptune PWM Audio & Microphone (`AUD_PWM`, `AUD_SD`, `MIC_CLK`, `MIC_DATA`, `LED[15:0]`):** Powered by `bgm_player.v` at `100 MHz` (~97.6 kHz 10-bit ultrasonic PWM DAC), synthesizing a 4-channel, 64-step retro game soundtrack (lead melody, 60 Hz chord arpeggiator, triangle bassline, and kick/LFSR-noise percussion) across four tracks (**Intro/Dialogue**, **Puzzle**, **Boss Battle**, and **Outro**). The PDM microphone illuminates `LED[15]` upon detecting ambient sound, while `LED[14:0]` show live hardware status flags.

---

## System Architecture & Repository Structure

```text
Till-Time-Reset/
├── Sources/
│   ├── Verilog/                  # Synthesizable Verilog HDL modules
│   │   ├── echo_nexys_top.v      # Board I/O, 25 MHz clk, debounce & 7-seg
│   │   ├── tt_um_vga_example.v   # 640x480 VGA sync, ticks & epilogue FSM
│   │   ├── bgm_player.v          # 4-channel PWM chiptune BGM synthesizer
│   │   ├── echo_core.v           # Game FSM, LFSR randomizer & 3 ghosts
│   │   ├── boss_core.v           # 2D boss flee AI, heart hazard & hits
│   │   ├── echo_level_rom.v      # 48 randomized 20x13 ASCII map layouts
│   │   ├── echo_level_info.v     # Start, switch & goal coordinates ROM
│   │   ├── echo_render.v         # Real-time pixel priority renderer
│   │   ├── text_overlay.v        # Scalable 8x8 ASCII bitmap font engine
│   │   ├── art_rom.v             # Cherry-tree dialogue background ROM
│   │   ├── scene_img_rom.v       # Title & story scene ROM (s1 - s6)
│   │   ├── portrait_rom.v        # Heroine normal & shy portrait ROMs
│   │   ├── sprite_rom.v          # 4-frame 32x32 player & ghost sprite ROM
│   │   ├── boss_rom.v            # 96x64 final boss pixel-art sprite ROM
│   │   ├── goal_rom.v            # Stage goals (Flower, Diamond, Heroine)
│   │   ├── hold_laser_rom.v      # Pure-hold button & laser gate ROMs
│   │   ├── wall_rom.v            # Level 1-3 32x32 wall texture ROMs
│   │   ├── floor_rom.v           # Level 1-3 32x32 floor texture ROMs
│   │   ├── life_face_rom.v       # 20x20 HUD active/lost life icon ROM
│   │   ├── s1_rom.v              # Confrontation scene ROM module
│   │   └── shy_rom.v             # Blushing expression ROM module
│   │
│   └── memory/                   # Pixel-art hex ROM files ($readmemh)
│       ├── title_art.mem         # Full-screen title artwork (320x240)
│       ├── intro_art.mem         # Cherry-tree background (320x240)
│       ├── s1.mem - s6.mem       # Villain & twist epilogue scenes
│       ├── face1_art - face3_art # Heroine normal portraits (.mem)
│       ├── shy1.mem, shy2.mem    # Heroine blushing portraits
│       ├── player_sprite.mem     # 4-frame 32x32 player/ghost walk
│       ├── boss_sprite.mem       # 96x64 final boss sprite
│       ├── life_normal/lost.mem  # 20x20 HUD life face icons
│       ├── goal_*.mem            # Flower, Diamond & Heroine goals
│       ├── hold_button.mem       # 32x32 floor hold-switch sprite
│       ├── laser_door.mem        # 32x32 locked laser gate sprite
│       ├── wall*.mem             # Level 1-3 32x32 wall textures
│       └── floor*.mem            # Level 1-3 32x32 floor textures
│
├── constraint/
│   └── nexys_a7.xdc              # Nexys A7-100T master pin constraints
│
└── README.md                     # Project documentation & Vivado guide
```

---

## How to Build & Run (Vivado)

1. **Clone the repository:**
   ```bash
   git clone https://github.com/salsabilafitriak/Till-Time-Reset.git
   ```
2. **Create a Vivado Project:**
   - Open **AMD/Xilinx Vivado® 2024.2** and create a new **RTL Project**.
   - Select the **Digilent Nexys A7-100T** board (FPGA Part: `xc7a100tcsg324-1`).
3. **Add Design Sources & Constraints:**
   - Add all `.v` files from `Sources/Verilog/` and all `.mem` files from `Sources/memory/` as **Design Sources** *(set file filter to `All Files` or `Memory Initialization Files` when selecting `.mem` files)*.
   - Add `constraint/nexys_a7.xdc` as the **Constraints** file.
   - Set `echo_nexys_top` as the **Top-Level Module**.
4. **Synthesize, Implement & Program the FPGA:**
   - Click **Run Synthesis**, followed by **Run Implementation**, and then **Generate Bitstream**.
   - Connect the Nexys A7-100T board to your PC via Micro-USB (JTAG) and connect a 60 Hz VGA monitor to the DE-15 VGA port.
   - Open **Hardware Manager → Open Target → Auto Connect**, then click **Program Device** using the generated `.bit` file.

---

## Hardware Demonstration Video

- **On-Board Gameplay & Hardware Demo:** [Watch on Google Drive](https://drive.google.com/file/d/1dUi-3-DFTXv8Oo6t_j2_EL0DA_G4mfD_/view?usp=drivesdk)

---

## Team Members

| Student ID | Name | Role & Contributions |
| :--- | :--- | :--- |
| 68070503494 | Salsabila Fitria Khairizahrah | Game Core & Logic: `echo_core.v`, FSM transitions, pure-hold switch & laser collision checks, 16-bit LFSR map randomizer, 60-second round timing, and boss integration |
| 68070503437 | Plaisilinee Chaipimpa | Story Intro & Graphics: Title and prologue screens, dialogue cutscenes, custom pixel-art tiles, and sprites (Player, Ghosts, Boss, HUD) |
| 68070503468 | Thae Htape Htar San | Top-Level & Rendering Pipeline: Game-to-display integration, VGA synchronization timing (`tt_um_vga_example.v`), button latching, ending cutscene control, and pixel rendering (`echo_render.v`) |
| 68070503418 | Thitirath Chamroentaweesup | Boss Core & Level Design: `boss_core.v` (2D boss flee AI, chasing enemy hazard, close-range hit detection) and 48 randomized puzzle map layouts (`echo_level_rom.v`, `echo_level_info.v`) |
| 68070503428 | Teerada Plakkrathok | Hardware Peripherals, Verification & Submission: Board I/O & audio testing (`echo_nexys_top.v`, `bgm_player.v`) on the Nexys A7-100T, final project report compilation, and demonstration video recording |
