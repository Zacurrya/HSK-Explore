#!/usr/bin/env python3
"""Normalize this specific Yu Garden source atlas, not an arbitrary spritesheet."""
from pathlib import Path
import argparse
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
X = [9,77,146,215,283,352,421,490,559,628,697,765,835,904,972,1041,1110,1179,1246]
Y = [9,84,157,230,304,389,489,578,675,751,852,936,1020,1103,1178]

def normalize(source: Path, output: Path, overwrite: bool = False):
    if output.exists() and not overwrite:
        raise FileExistsError(f"{output} exists; use --overwrite only after backing up edits")
    image = Image.open(source).convert("RGBA")
    if image.size != (1254, 1254):
        raise ValueError("Unexpected source dimensions: remeasure the grid instead of guessing")
    atlas = Image.new("RGBA", (576, 448))
    for row in range(14):
        for col in range(18):
            if (col, row) == (17, 0):
                continue
            full = row < 4 or (row == 8 and col < 13)
            for y in range(32):
                for x in range(32):
                    sx = X[col] + 2 + int((x + .5) * (X[col+1] - X[col] - 4) / 32)
                    sy = Y[row] + 2 + int((y + .5) * (Y[row+1] - Y[row] - 4) / 32)
                    r, g, b, a = image.getpixel((sx, sy))
                    lo, hi = min(r,g,b), max(r,g,b)
                    # Source-specific conservative mask; avoid erasing cream plaster.
                    clear = (lo >= 218 and hi-lo <= 9 and a <= 246) or (lo >= 245 and hi-lo <= 4)
                    if full or not (clear or a < 120):
                        atlas.putpixel((col*32+x, row*32+y), (r,g,b,255))
    output.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(output)
    print(f"Wrote {output}: 18 x 14 cells, 32 px, no gutters; 251 populated cells")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT/"assets/tilesets/yu_garden.png")
    parser.add_argument("--output", type=Path, default=ROOT/"assets/art/tilesets/yu_garden_native.png")
    parser.add_argument("--overwrite", action="store_true")
    args = parser.parse_args()
    normalize(args.source, args.output, args.overwrite)
