"""Pack the authored photo props and plaza tiles. Never rebuild scene nodes.

Default: verify the four packed arrays. Use --replace to apply art/atlas edits
to those arrays only. The scene, frontage, actors, and colliders live in Godot.
"""
import argparse
import base64
import re
import struct
from pathlib import Path

SCENE = Path(__file__).resolve().parents[1] / "scenes/chapter_02_shanghai/day_pearl_forecourt.tscn"
COLORS = {
    ".": "00000000", "k": "221f33ff", "s": "40506aff", "l": "859daaff",
    "p": "fac38fff", "r": "d55657ff", "t": "67c4dbff", "w": "fffcddff", "h": "f5d58dff",
}
CAMERA = (
    ".....kkk.....",
    ".kkkklwlkkkk.",
    ".kllssslrrsk.",
    ".kskwwttkkwk.",
    "ppskltstkskpp",
    "ppsktslskskpp",
    "kpskkkkkssppk",
    "kkksssssskkk.",
    "..kkkkkkkk...",
)
FLASH = (
    "...h...",
    "...w...",
    "..hwh..",
    "hwwwwwh",
    "..hwh..",
    "...w...",
    "...h...",
)


def pixels(pattern):
    return bytes.fromhex("".join(COLORS[ch] for row in pattern for ch in row))


def tiles(cells):
    # Godot format version 0: cell, source, atlas coordinates, alternative.
    return bytes(2) + b"".join(struct.pack("<6H", x, y, 0, u, v, 0) for x, y, u, v in cells)


def paving():
    for y in range(5, 14):
        for x in range(24):
            base = 4 if 9 <= x < 15 else 8 if 8 <= x < 16 or y in (6, 11) else 0
            yield x, y, base + (x + 2 * y) % 4, 0


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--replace", action="store_true")
    args = cli.parse_args()
    text = SCENE.read_text(encoding="utf-8")
    changed = []
    for name, raw in {
        "HandheldPixels": pixels(CAMERA),
        "TwinklePixels": pixels(FLASH),
        "CityPlaza": tiles(paving()),
        "Bedding": tiles((x, 6, 8 + x % 3, 3) for x in range(24) if x < 8 or x >= 16),
    }.items():
        label = f'id="{name}"' if name.endswith("Pixels") else f'name="{name}"'
        start = text.index(label)
        end = text.index("\n\n", start)
        match = re.compile(r'PackedByteArray\("([^"]*)"\)').search(text, start, end)
        if not match:
            raise ValueError("No packed data for " + name)
        encoded = base64.b64encode(raw).decode("ascii")
        if encoded != match.group(1):
            text = text[:match.start(1)] + encoded + text[match.end(1):]
            changed.append(name)
    if changed:
        if not args.replace:
            raise SystemExit("Review manual edits before replacing: " + ", ".join(changed))
        SCENE.write_text(text, encoding="utf-8")
    print("Gate 1 camera, shutter, plaza paving and planting verified.")


if __name__ == "__main__":
    main()
