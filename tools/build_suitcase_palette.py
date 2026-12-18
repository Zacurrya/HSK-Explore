#!/usr/bin/env python3
"""Bake colour variants of existing player-case sprites, preserving pixel masks."""
from pathlib import Path
import argparse

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/art"
# Order is the saved picker order: yellow, blue, red, jade, violet.
PALETTES = [
    ("ffec87", "ffba30", "e28821", "a6532e"),
    ("92c7ff", "527eed", "3658ab", "283978"),
    ("ff9980", "f4535a", "cc3450", "862547"),
    ("a1dfb3", "56ae87", "398167", "265544"),
    ("e5bdff", "b37ed9", "8a54b0", "533766"),
]

def rgba(text: str) -> tuple[int, ...]:
    return tuple(bytes.fromhex(text)) + (255,)

def swap(source: Image.Image, old: tuple[str, ...], new: tuple[str, ...]) -> Image.Image:
    mapping = {rgba(a): rgba(b) for a, b in zip(old, new, strict=True)}
    out = Image.new("RGBA", source.size)
    out.putdata([mapping.get(p, p) for p in source.getdata()])
    return out

def bake() -> Image.Image:
    rollers = Image.open(ART / "props/rollers.png")
    rack = Image.open(ART / "props/express_coach/player_case.png")
    pedal = Image.open(ART / "vehicles/pedal_bike.png").crop((0, 456, 288, 532))
    out = Image.new("RGBA", (341, 76 * len(PALETTES)))
    shell = rollers.crop((44, 0, 66, 32))
    for row, palette in enumerate(PALETTES):
        y = row * 76
        out.paste(swap(shell, PALETTES[0], palette), (0, y))
        out.paste(swap(rack, ("ecb369", "bf7940"), palette[:2]), (22, y))
        out.paste(swap(pedal, ("e7a751", "c17a3e", "814831"), palette[:3]), (53, y))
    return out

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="New destination for the reviewable PNG")
    args = parser.parse_args()
    with args.output.open("xb") as file:
        bake().save(file, format="PNG")
