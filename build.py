#!/usr/bin/env python3
"""Build the Vidiot bench test ROM.

Assembles src/vidtest.asm with the A09 assembler, then writes an 8K
2764 image (unused bytes $FF) with a checksum byte at $FFEF so the whole
image sums to $FF, the same rule the Vidiot self-test uses for U12.

Usage:  python3 tools/build.py [path-to-a09]
Output: build/VIDTEST_U12.bin, build/vidtest.lst
"""
import os, subprocess, sys, zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
OUT = os.path.join(ROOT, "build")
A09 = sys.argv[1] if len(sys.argv) > 1 else "a09"

os.makedirs(OUT, exist_ok=True)
s19 = os.path.join(OUT, "vidtest.s19")
lst = os.path.join(OUT, "vidtest.lst")
r = subprocess.run([A09, "-s" + s19, "-l" + lst, "vidtest.asm"],
                   cwd=SRC, capture_output=True, text=True)
print(r.stdout.strip())
if r.returncode != 0 or "0 error(s)" not in open(lst).read():
    sys.exit("Assembly failed - see build/vidtest.lst")

img = bytearray([0xFF] * 8192)
for line in open(s19):
    if not line.startswith("S1"):
        continue
    n = int(line[2:4], 16)
    addr = int(line[4:8], 16)
    data = bytes.fromhex(line.strip()[8:8 + 2 * (n - 3)])
    if not 0xE000 <= addr <= 0xFFFF:
        sys.exit(f"Data outside $E000-$FFFF at ${addr:04X}")
    img[addr - 0xE000:addr - 0xE000 + len(data)] = data

img[0x1FEF] = 0
img[0x1FEF] = (0xFF - sum(img)) & 0xFF
assert sum(img) & 0xFF == 0xFF

binf = os.path.join(OUT, "VIDTEST_U12.bin")
open(binf, "wb").write(img)
print(f"Wrote {binf}")
print(f"CRC32 {zlib.crc32(img):08X}   byte sum {sum(img) & 0xFF:02X}")
