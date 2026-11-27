# Vidiot Bench Test ROM

A free bench test ROM for the Bally **Vidiot** video board (AS-2518-121) used in Baby Pac-Man. Burn it to a 2764 EPROM, put it in **U12**, and the board puts up a test screen on its own. You don't need the MPU board, the game ROMs, or the game.

![Test screen (emulated)](docs/screen-emulated.png)

## What it tests

| On screen | What it proves |
| --- | --- |
| Title bar and 15 colour bars | 6809, U12, RAM, PIA bus, VDP and VRAM are working; the video output and colour stage are good |
| Character set | VRAM pattern and colour tables load correctly |
| 4 moving sprites (bottom) | Sprite engine and VDP timing |
| Switch matrix rows J2-10, J2-14, J2-15, J2-16 | Each switch input on J2-2 to J2-5, on all four strobe rows. A key lights yellow while it is held |
| Sound code / SENT | The video-to-sound link and the on-board sound section (6803, U29, DAC, amp) |

## Using it

1. Download `VIDTEST_V1.3_U12_2764.bin` from the [Releases](../../releases) page and burn it to a 2764 (27C64).
2. Fit it in **U12**. U9, U10 and U11 can stay empty.
3. Connect power and a monitor to J4. The MPU doesn't need to be connected.
4. Power up. The test screen appears within a second.

The test ROM skips the Vidiot's power-up self-test (the LED flashes), so a board that stops at a flash count with the game ROMs can still be looked at with this ROM.

### Controls

| Input | Action |
| --- | --- |
| Joystick RIGHT / LEFT | Next / previous sound code ($00-$1F) |
| Joystick UP | Play the selected sound code |
| SW1 (video test) | Restarts the test ROM |

Until a joystick input is pressed, the sound tester runs in **AUTO** mode and plays the next code every 3 seconds. The first press switches it to **MANUAL**.

### Switch test panel

To test switch inputs on the bench without a cabinet, build the small panel in [docs/switch-panel.png](docs/switch-panel.png): 8 tactile switches, each with a 1N4148 diode in series (band toward the return line).

| Switch | Strobe | Return |
| --- | --- | --- |
| UP / DOWN / LEFT / RIGHT | J2-10 | J2-2 / J2-3 / J2-4 / J2-5 |
| A1 / A2 / A3 / A4 | J2-14 | J2-2 / J2-3 / J2-4 / J2-5 |

Rows J2-15 (B1-B4) and J2-16 (C1-C4) work the same way if you want all 16 positions. No extra resistors are needed; the Vidiot already has them.

## Building from source

You need the [A09 assembler](https://github.com/Arakula/A09) and Python 3.

```
python3 tools/build.py path/to/a09
```

This writes `build/VIDTEST_U12.bin` and a listing. The image is padded with $FF and has a checksum byte at $FFEF, so the whole ROM sums to $FF.

**V1.3 release image:** CRC32 `C9429BFC`, byte sum `FF`.

### Using a 27512 instead of a 2764

`VIDTEST_V1.3_U12_27512.bin` (on the Releases page) is the same 8K image repeated eight times to fill a 64K 27512. The 27512's extra address pins sit where the 2764 has VPP, /PGM and NC, so they could be high or low in the socket. With the image in every 8K bank, the board reads the same code whichever bank it lands on. The 27512 image's CRC32 is `51F38AF6`.

## Files

| Path | Contents |
| --- | --- |
| `src/vidtest.asm` | Main source (6809) |
| `src/font.inc` | 8×8 character set |
| `src/sprites.inc` | Sprite shapes |
| `tools/build.py` | Assemble and make the 8K image |
| `docs/` | Screenshot and switch panel layout |

## Licence and disclaimer

MIT License, see [LICENSE](LICENSE). All code and graphics here are original. The repository contains no Bally/Midway program code, ROM images or artwork. Bally, Midway and Baby Pac-Man are trademarks of their owners; this project isn't affiliated with them. Use it at your own risk.

From [ThatOldPinball.com](https://thatoldpinball.com), which also makes a new replacement Vidiot board.
