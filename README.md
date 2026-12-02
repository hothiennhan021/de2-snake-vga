# FPGA Snake Game with VGA Display on Altera DE2

A hardware implementation of the classic **Snake** arcade game written in **Verilog HDL** for the **Altera (Terasic) DE2** FPGA development board (Cyclone II `EP2C35F672C6`). The system drives a **640×480 @ 60 Hz VGA** monitor in real time, supports on-board push-button/switch and PS/2 keyboard inputs, and displays live score, high score, level, and game telemetry on the DE2's 7-segment displays and red LEDs.

> **Course Project** — `CE213.Q22: Digital System Design with HDL`  
> Faculty of Computer Engineering, University of Information Technology (UIT) — VNU-HCM  
> **Instructor:** M.Sc. Hồ Ngọc Diễm

---

## Key Features

- **Real-Time 640×480 @ 60 Hz VGA Output**: Custom VGA timing generator (`25 MHz` pixel clock derived from `50 MHz` system clock) rendering a `40 × 30` tile grid (`16 × 16` px per tile) with a `26 × 26` playable arena and state-colored HUD border.
- **5-State Game FSM**: Clean state management across `MENU` (with custom pixel-drawn `SNAKE` banner), `PLAYING`, `PAUSE` (dithered overlay with pause bars), `GAME_OVER`, and `WIN` (gold-framed victory banner).
- **4 Difficulty Levels**: Selectable via `SW[17:16]`, each with a distinct color theme and progressive static obstacle/trap layouts (`0`, `4`, `8`, and `12` traps).
- **Dynamic Speed Scaling**: Game tick rate accelerates smoothly as the player's score increases—from `5 Hz` (`200 ms`/step at score `0`) up to `25 Hz` (`40 ms`/step at score `≥ 20`).
- **Bonus & Power-Up Mechanics**:
  - **Big Apple**: Spawns for `50` ticks after every 5 regular apples eaten, awarding `+3` points (regular apple: `+1` point, max score `99`).
  - **LFSR Food Generator**: 16-bit Linear Feedback Shift Register (`0xACE1` seed) ensuring food never spawns on the snake's body or traps.
  - **Shield & Slow-Mo (PS/2 Keyboard)**: One-time collision shield (`S`) and `1.5×` speed slowdown for `100` ticks (`L`).
- **On-Board Telemetry**: Live score, high score, and level on `HEX7..HEX0` 7-segment displays, plus real-time FSM state, level, power-up, and snake-length indicators on `LEDR[17:0]`.

---

## System Architecture

```mermaid
flowchart LR
    subgraph Inputs["DE2 Board Inputs"]
        CLK["CLOCK_50 (50 MHz)"]
        KEY["KEY[3:0]"]
        SW["SW[2:0], SW[17:16]"]
        PS2["PS2_CLK / PS2_DAT"]
    end

    subgraph Top["de2_top"]
        subgraph Core["snake_top"]
            DB["debounce (x4)"]
            PS2M["ps2_keyboard"]
            FSM["game_fsm"]
            DIV["clock_divider"]
            LOGIC["game_logic"]
            HEX["hex7seg (x6)"]
        end
        VGA["vga_controller"]
        DRAW["game_draw"]
    end

    subgraph Outputs["DE2 Board Outputs"]
        MON["VGA Monitor (640x480)"]
        SEG["HEX7..HEX0"]
        LED["LEDR[17:0]"]
    end

    KEY --> DB --> LOGIC
    PS2 --> PS2M --> LOGIC
    PS2M --> FSM
    SW --> FSM
    CLK --> Core
    CLK --> VGA
    FSM --> LOGIC
    DIV --> LOGIC
    LOGIC --> DIV
    LOGIC --> FSM
    LOGIC --> HEX --> SEG
    LOGIC --> LED
    LOGIC --> DRAW
    VGA --> DRAW --> MON
```

### Game State Machine (`game_fsm`)

```mermaid
stateDiagram-v2
    [*] --> MENU : rst (SW[0])
    MENU --> PLAYING : button_start (latches SW[17:16] level)
    PLAYING --> PAUSE : button_pause
    PAUSE --> PLAYING : button_pause / button_start
    PLAYING --> GAME_OVER : collision
    PLAYING --> WIN_ST : win (Level 1, score >= 10)
    GAME_OVER --> MENU : button_start
    WIN_ST --> MENU : button_start
```

---

## Controls & I/O Mapping

### On-Board Switches & Push Buttons (DE2)

| Signal | Function | Notes |
| :--- | :--- | :--- |
| `SW[0]` | System Reset | Resets FSM, score, high score, and snake position |
| `SW[1]` | Start / Restart | Rising-edge triggered |
| `SW[2]` | Pause / Resume | Rising-edge triggered |
| `SW[17:16]` | Level Select | `00`: Level 1 (0 traps) · `01`: Level 2 (4 traps) · `10`: Level 3 (8 traps) · `11`: Level 4 (12 traps) |
| `KEY[0]` | Move **Up** | Active-low, ~10 ms hardware debounced |
| `KEY[1]` | Move **Down** | Active-low, ~10 ms hardware debounced |
| `KEY[2]` | Move **Right** | Active-low, ~10 ms hardware debounced |
| `KEY[3]` | Move **Left** | Active-low, ~10 ms hardware debounced |

### PS/2 Keyboard Mapping *(Implemented in RTL)*

| Key | Scan Code | Function |
| :--- | :--- | :--- |
| `↑` / `↓` / `←` / `→` | `E0 75` / `E0 72` / `E0 6B` / `E0 74` | Directional movement |
| `Enter` | `5A` | Start / Restart / Resume |
| `P` | `4D` | Pause / Resume |
| `S` | `1B` | Activate Shield (1 charge per game) |
| `L` | `4B` | Activate Slow-Mo (`1.5×` slower for 100 ticks) |

> **Note:** The `ps2_keyboard.v` controller is fully integrated in the RTL design, but hardware verification was performed using the on-board `KEY[3:0]` buttons and `SW` switches due to the unavailability of a physical PS/2 keyboard during lab testing.

### 7-Segment Displays & Red LEDs

| Display / LED | Indication |
| :--- | :--- |
| `HEX7`–`HEX6` | High Score (`00`–`99`) |
| `HEX5`–`HEX4` | Current Score (`00`–`99`) |
| `HEX3`, `HEX0` | Separator dash (`-`) |
| `HEX2`–`HEX1` | Current Level (`01`–`04`) |
| `LEDR[3:0]` | Active FSM state: `[0]` Playing, `[1]` Game Over, `[2]` Win, `[3]` Pause |
| `LEDR[6:4]` | Active effects: `[4]` Shield, `[5]` Slow-Mo, `[6]` Big Apple spawned |
| `LEDR[10:7]` | Current level one-hot indicator (Level 1–4) |
| `LEDR[17:11]` | Current snake length in binary (max `63`) |

---

## Project Structure

```text
.
├── BaoCao_23521073_23520496_23521062.pdf         # Full project report (Vietnamese)
├── Slide_23521073_23520496_23521062.pptx.pptx    # Presentation slides (Vietnamese)
└── Doan/                                         # Altera Quartus II project & Verilog RTL
    ├── Doan.qpf                                  # Quartus II project file
    ├── Doan.qsf                                  # Device & DE2 pin assignments (EP2C35F672C6)
    ├── de2_top.v                                 # Top-level DE2 wrapper (VGA + snake_top)
    ├── snake_top.v                               # Core integration, BCD conversion, HEX & LEDR drivers
    ├── game_fsm.v                                # 5-state game FSM & level latching
    ├── game_logic.v                              # Snake movement, collision, LFSR food, traps, power-ups
    ├── game_draw.v                               # Pixel color generator, level themes & state overlays
    ├── vga_controller.v                          # 640x480 @ 60 Hz VGA sync & coordinate generator
    ├── clock_divider.v                           # Score-adaptive game tick generator with slow-mo support
    ├── debounce.v                                # 2-FF synchronizer + 10 ms button debouncer
    ├── ps2_keyboard.v                            # PS/2 scan-code receiver & decoder
    ├── hex7seg.v                                 # Active-low 7-segment BCD decoder
    └── randomfood.v                              # Standalone 16-bit LFSR food coordinate module
```

---

## Build & Deployment (Quartus II)

### Prerequisites
- **Altera Quartus II 13.0 SP1** (required for Cyclone II device support)
- **Altera/Terasic DE2** board (`EP2C35F672C6`) + USB-Blaster cable
- VGA-compatible monitor & VGA cable

### Steps
1. Open `Doan/Doan.qpf` in **Quartus II 13.0 SP1**.
2. Verify that `de2_top` is set as the top-level entity (already configured in `Doan.qsf` along with all DE2 pin assignments).
3. Run **Processing → Start Compilation** to synthesize and generate the `.sof` bitstream.
4. Connect the DE2 board via USB-Blaster, open **Tools → Programmer**, select the generated `output_files/Doan.sof`, and click **Start**.
5. Connect a VGA monitor to the DE2 VGA port, toggle `SW[0]` to reset, select a level on `SW[17:16]`, flip `SW[1]` to start, and play using `KEY[3:0]`.

---

## Team Members

| Student ID | Name | Responsibilities |
| :--- | :--- | :--- |
| `23521073` | **Hồ Thiện Nhân** | DE2 top-level integration, `KEY`/`SW` input processing, 7-segment display, synthesis/flashing & hardware testing, report & slides |
| `23520496` | **Trần Trung Hiếu** | Game FSM, snake movement, food/scoring mechanics, collision & win/lose logic, report & slides |
| `23521062` | **Trần Phạm Phúc Nguyên** | VGA controller, graphics rendering (playfield, walls, snake, food, obstacles, overlays), report & slides |
