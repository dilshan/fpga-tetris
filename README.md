# FPGA Tetris for Tang Primer 20K

This project contains a classic Tetris game as a soft-core for the [Sipeed Tang Primer 20K](https://wiki.sipeed.com/hardware/en/tang/tang-primer-20k/primer-20k.html) FPGA development board. The board is based on the [Gowin GW2A-LV18PG256C8/I7](https://www.gowinsemi.com/upload/database_doc/1830/document/6a595641cd97e.pdf) FPGA base SoM.

![Game on HDMI monitor](https://raw.githubusercontent.com/dilshan/fpga-tetris/refs/heads/main/resources/fpgatetris-720p.jpg)

The entire design is written in pure Verilog HDL. It does not contain a soft-core or hard-core CPU, and there is no firmware or software running on the FPGA. The game logic, collision detection, random piece generator, scoring, video timing, text and icon rendering, TMDS/HDMI encoding, and the music and sound-effect generators are all implemented as dedicated hardware modules in this repository. The project uses no third-party IP cores, libraries or external dependencies. The only vendor-specific elements are the Gowin device primitives (PLL, clock divider, and LVDS output buffer) that the FPGA fabric provides for clock generation and HDMI output. These primitives are part of the device itself, so the project builds with the standard Gowin EDA toolchain alone.

[![Gameplay video](https://img.youtube.com/vi/5S_9VKbXn-c/maxresdefault.jpg)](https://www.youtube.com/watch?v=5S_9VKbXn-c)

Video output is provided through the dock's HDMI connector at a 640×480 resolution and 60 Hz refresh rate. Music and sound effects are generated using the dock's [PT8211](https://www.princeton.com.tw/Portals/0/activeforums_Attach/PT8211_s.pdf) DAC and output through the 3.5 mm jack on the board.

To control the game, you can use the onboard buttons or attach an external joystick module through the MIC-ARRAY (*J14*) header. The pinouts and mapping between the board and the joystick module are shown below.

| J14 header pin | FPGA pin | Function         | Joystick header | Joystick pin |
|----------------|----------|------------------|-----------------|--------------|
| 3 or 4         | GND      | Common           | COM             | 1            |
| 7              | T8       | Move left        | LFT             | 4            |
| 8              | P8       | Move right       | RHT             | 5            |
| 9              | R8       | Rotate clockwise | UP              | 2            |
| 10             | T7       | Soft drop        | DWN             | 3            |
| 11             | T6       | New game / Restart    | MID        | 6            |
| 12             | P6       | Mute music (toggle)   | SET        | 7            |
| 5              | P9       | Mute effects (toggle) | RST        | 8            |

![Joystick module](https://raw.githubusercontent.com/dilshan/fpga-tetris/refs/heads/main/resources/fpga-tetris-keypad-720p.jpg)

If you are using the dock's onboard buttons, the game functions are mapped as follows.

| Button | FPGA pin | Function                      |
|--------|----------|-------------------------------|
| S0     | T10      | Move left (repeats while held)  |
| S1     | T3       | Move right (repeats while held) |
| S2     | T2       | Rotate clockwise              |
| S3     | D7       | Soft drop (hold)              |
| S4     | C7       | New game / Restart            |

For debugging purposes, the onboard LEDs provide the following information.

| LED  | Meaning                                   |
|------|-------------------------------------------|
| LED2 | Heartbeat, about 1 Hz.                    |
| LED3 | Game in progress.                         |
| LED4 | Lights for half a second on a line clear. |
| LED5 | Blinks when the game is lost.             |

## Components

To run FPGA Tetris, you need the following components:

* [Sipeed Tang Primer 20K FPGA development board](https://s.click.aliexpress.com/e/_c2xM0OeH).
* HDMI display and cable.
* Headphones or speakers (3.5mm audio input).
* Optional external [joystick module](https://s.click.aliexpress.com/e/_c3aQHokt) and 8-way [male-to-female jumper cable](https://s.click.aliexpress.com/e/_c3KFpk2d).

![Tang Primer 20K and Joystick in prototype assembly.](https://raw.githubusercontent.com/dilshan/fpga-tetris/refs/heads/main/resources/fpga-tetris-720p.jpg)

## Build and program the FPGA

To build the source code, download and install [Gowin EDA](https://www.gowinsemi.com/en/support/home/) version 1.9.12 or newer. (*This project was built using the full version of Gowin EDA 1.9.12.04.*) After installation, follow the steps below.

> Before carrying out the steps below, make sure to connect HDMI and headphones or speakers to the dock and power it on.

1. Click **File > Open** and choose `tetris.gprj`.
2. In the **Process** tab, run **Place & Route** (or click the **Run Place & Route** button in the main toolbar).
3. Open the **Programmer** from the **Tools** menu or from the Gowin EDA installation directory (located at `Programmer/bin/programmer`).
4. Choose your programming mode:
   * To try it out, select **SRAM Mode > SRAM Program** (lost at power-off).
   * To keep it permanent, select **External Flash Mode > exFlash Erase, Program thru GAO-Bridge**.
5. Select `impl/pnr/tetris.fs` and program.

> **Note:** For dock revisions before 3714, set DIP switch 1 down to enable the core board. If LED0 and LED1 stay lit and nothing happens, this is the cause.

## Gameplay

The game follows standard Tetris controls. The playfield is 10×20 with seven pieces chosen at random. A piece locks when it cannot fall at its next gravity step, so there is one step of time to slide it. To avoid confusion, soft drop must be released and pressed again for each new piece.

The level rises every 10 lines, and the pieces fall faster (48 frames per row at level 0, 3 frames per row from level 15).

| Lines at once | Points             |
|---------------|--------------------|
| 1             | 40 × (level + 1)   |
| 2             | 100 × (level + 1)  |
| 3             | 300 × (level + 1)  |
| 4             | 1200 × (level + 1) |
| Soft drop     | 1 per row          |

The multiplier stops growing at level 15.

## License

Copyright (c) 2026 Dilshan R Jayakody. This project is released under the [MIT License](LICENSE). 

Tetris is a registered trademark of its owner. This is an independent learning project. It is not affiliated with, sponsored by or endorsed by The Tetris Company.
