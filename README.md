# Till Time Reset: The Weight of an Echo

A story-driven 2D time-loop puzzle and action game built in Verilog HDL for the **Nexys A7-100T** FPGA board with a 640×480 @ 60 Hz VGA monitor. It blends a dating-sim storyline with cooperative time-loop grid puzzles (inspired by *Unloop VR* and *Saint Spell*) and a real-time final boss battle.

Developed for **CPE222 Digital Electronics and Logic Design**, Department of Computer Engineering, Faculty of Engineering, King Mongkut's University of Technology Thonburi (KMUTT), Academic Year 2569 B.E. (2026).

---

## Table of Contents
* [Gameplay Overview](#gameplay-overview)
* [Hardware & Software Requirements](#hardware--software-requirements)
* [Controls & Board I/O](#controls--board-io)
* [System Architecture & Verilog Modules](#system-architecture--verilog-modules)
* [How to Build & Run (Vivado)](#how-to-build--run-vivado)
* [Team Members](#team-members)

---

## Gameplay Overview

1. **Title Screen, Cutscenes & Ending Sequence:**
   * Uses dedicated artwork ROMs (`art_rom` and `scene_img_rom` with `title_art.mem` and `s1.mem`–`s6.mem`) alongside 170×230 character portraits and an 8×8 bitmap dialogue overlay to display the title screen and story scenes between stages.
   * Features interactive story choices between stages controlled via hardware slide switches (`SW[1]` to toggle choices and `SW[0]` to confirm).
   * Concludes with a multi-phase twist ending sequence that finishes on a `"THE END"` banner.

2. **Time-Loop Puzzle Stages (Levels 1–3 on a 20 × 13 Grid):**
   * Each puzzle round gives the player **60 seconds** (100 game steps) to reach the goal tile (`G`).
   * Every movement step is recorded in memory. When time runs out or `BTNC` is pressed, up to three past runs (`g0`, `g1`, `g2`) replay simultaneously as blue-shifted ghosts to hold down floor switches (`A`, `B`) and unlock laser gates (`a`, `b`).
   * **Stage Progression:**
     * **Level 1 (Flower):** Introduces Switch `A` and Laser Door `a`.
     * **Level 2 (Diamond):** Introduces Switch `B` and Laser Door `b`.
     * **Level 3 (Rescue):** Requires coordinating ghosts on both `A` and `B` to unlock the path to the goal.

3. **Final Boss Arena:**
   * After clearing Level 3, the game transitions into an open arena against the **Glitch Monster (67 HP)**.
   * The player has **3 lives** and must dodge the chasing heart hazard while moving within close range of the boss and toggling `SW[15]` to deliver **"Bold Confession"** strikes (7 hits to defeat).
   * The boss flashes white and knocks the player back 2 tiles whenever a close-range strike connects.

---

## Hardware & Software Requirements
* **FPGA Board:** Digilent Nexys A7-100T (`xc7a100tcsg324-1`)
* **Display & Peripherals:** 640×480 @ 60 Hz VGA Monitor, VGA Cable, Micro-USB Cable
* **Software:** AMD Vivado 2024.2, Python 3 (with Pillow for `.png` to `.mem` conversion)

---

## Controls & Board I/O

| Input / Output | Pin / Signal | Function |
| :--- | :--- | :--- |
| **Move Up / Down / Left / Right** | `BTNU`, `BTND`, `BTNL`, `BTNR` | Move player across the 20×13 grid or boss arena |
| **Commit Loop** | `BTNC` | End current puzzle round early and save a replay ghost |
| **Start / Advance / Confirm** | `SW[0]` | Start game, advance dialogue lines, and confirm dialogue choices |
| **Toggle Dialogue Choice** | `SW[1]` | Switch between Choice 1 and Choice 2 during story prompts |
| **Restart Stage** | `SW[4]` | Restart the current stage with a new randomized map variation |
| **Slow-Motion Mode** | `SW[7]` | Slow down game step speed for easier movement and strike timing |
| **Boss Attack** | `SW[15]` | Perform close-range "Bold Confession" strike in the boss arena |
| **System Reset** | `CPU_RESETN` | Reset the entire system back to the title screen |
| **7-Segment Display** | `CA–CG`, `AN[7:0]` | Shows 60→00s round timer in puzzles and remaining Boss HP in boss fight |

---

## System Architecture & Verilog Modules
* `echo_nexys_top.v`: Top-level board wrapper handling clock division (100 MHz to 25 MHz), button/switch debouncing, 7-segment display, LEDs, and audio/VGA I/O.
* `tt_um_vga_example.v`: VGA 640×480 @ 60 Hz timing generator, game tick divider, and input edge-latching logic.
* `echo_core.v`: Main game controller managing the FSM, cutscenes, grid collision, 3-life tracking, and ghost replay memory.
* `boss_core.v`: Boss arena logic controlling boss flee AI, chasing heart hazard, close-range hit detection, and knockback.
* `echo_level_rom.v` & `echo_level_info.v`: Stores 48 randomized 20×13 room layouts across Levels 1–3 along with switch/goal coordinates.
* `echo_render.v`: Real-time pixel renderer combining ROM sprites, dialogue boxes, HUD bars, and layer priority ordering.
* `bgm_player.v`: 4-track PWM chiptune background music synthesizer.

---

## How to Build & Run (Vivado)
1. Open **Vivado 2024.2** and create a new RTL project targeting `xc7a100tcsg324-1` (Nexys A7-100T).
2. Add all Verilog source files (`.v`), memory initialization files (`.mem`), and the constraints file (`.xdc`) to the project.
3. Set `echo_nexys_top` as the Top Module.
4. Run **Generate Bitstream**, open **Hardware Manager**, and program the Nexys A7-100T board.

---

## Team Members
* **Salsabila Fitria Khairizahrah** — Core Game Logic, FSM & Ghost Replay System
* **Plaisilinee Chaipimpa** — Story Script, Dialogue System & Pixel-Art Assets
* **Thae Htape Htar San** — Top-Level Hardware Integration & VGA Rendering Pipeline
* **Thitirath Chamroentaweesup** — Boss Battle Logic & Puzzle Level Design
* **Teerada Plakkrathok** — Hardware Verification, Documentation & Demo Video
```[cite: 35]

หากคุณหมายถึงโค้ดส่วนอื่น (เช่น โค้ด Verilog เดิมอย่าง `echo_level_info.v` หรือ `echo_render.v` ที่อยู่ในประวัติแชท) แจ้งชื่อไฟล์ได้เลยครับ ผมดึงมาให้ได้ทันที
