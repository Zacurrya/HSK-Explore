#!/usr/bin/env python3
"""Paint a native 32px Shanghai metro materials kit (editor-time, no copied textures)."""
import json
import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
NAME = "shanghai_metro_finishes"
SIZE = 32
COLS, ROWS = 12, 8
COLORS = [
    ("cool_granite", (157, 166, 165)),
    ("warm_limestone", (172, 166, 148)),
    ("basalt", (101, 115, 117)),
    ("light_terrazzo", (190, 190, 176)),
]
TILE_WITH_WALKABLE_GROUND, TACTILE, PLATFORM_MARK, INLAY, WALL = range(5)


def tone(color, value):
    return tuple(max(0, min(255, q + value)) for q in color)


def slab(base, row, col):
    """Independent hand-size chips; every material edge has the same base RGB."""
    tile = Image.new("RGBA", (SIZE, SIZE), base)
    d = ImageDraw.Draw(tile)
    rng = random.Random(270541 + row * 53 + col * 7)
    for _ in range(23 if row == 3 else 15):
        x, y = rng.randrange(2, 29), rng.randrange(2, 30)
        dx = 1 if rng.random() < .3 else 0
        contrast = rng.choice((-15, -12, -9, -6, 5, 8, 11, 14)) if row == 3 else rng.choice((-10, -8, -5, -4, 4, 5, 7, 9))
        d.line((x, y, x + dx, y), fill=tone(base, contrast))
    if col in (5, 7):
        d.line((0, 15, 31, 15), fill=tone(base, -19))
        d.line((0, 16, 31, 16), fill=tone(base, 11))
    if col in (6, 7):
        d.line((15, 0, 15, 31), fill=tone(base, -19))
        d.line((16, 0, 16, 31), fill=tone(base, 11))
    return tile


def segments(d, arms, shade, lo, hi):
    """Orthogonal arms share an edge signature; don't rotate pixel-lit ground."""
    d.rectangle((lo, lo, hi, hi), fill=shade)
    for k, rect in {
        "N": (lo, 0, hi, lo), "E": (hi, lo, 31, hi),
        "S": (lo, hi, hi, 31), "W": (0, lo, lo, hi),
    }.items():
        if k in arms:
            d.rectangle(rect, fill=shade)


def tactile(arms):
    tile = Image.new("RGBA", (SIZE, SIZE))
    d = ImageDraw.Draw(tile)
    if not arms:
        d.rectangle((0, 0, 31, 31), fill="#805e37")
        d.rectangle((1, 1, 30, 30), fill="#c2a368")
        for x in range(2, 32, 4):
            for y in range(3, 31, 4):
                d.point((x, y), fill="#ebd48e")
                d.point((x, y+1), fill="#9d7c45")
        return tile
    segments(d, arms, "#8e724b", 10, 21)
    segments(d, arms, "#cbae6f", 11, 20)
    # Inset rib highlights follow actual guidance direction, even in junctions.
    for p in (12, 16, 19):
        if "N" in arms: d.line((p, 0, p, 11), fill="#e2c788")
        if "E" in arms: d.line((20, p, 31, p), fill="#e2c788")
        if "S" in arms: d.line((p, 20, p, 31), fill="#e2c788")
        if "W" in arms: d.line((0, p, 11, p), fill="#e2c788")
    if arms in ("EW", "NS"):
        for p in (12, 16, 19):
            if arms == "NS": d.line((p, 11, p, 20), fill="#e2c788")
            else: d.line((11, p, 20, p), fill="#e2c788")
    else:
        for p in (13, 18):
            for q in (13, 18):
                d.point((p, q), fill="#e2c788")
    return tile


def platform(col):
    tile = Image.new("RGBA", (SIZE, SIZE))
    d = ImageDraw.Draw(tile)
    if col <= 4:
        # Parallel platform edge / noses, aligned to y16. Caps turn in, not across the walking band.
        left = 9 if col == 1 else 0
        right = 22 if col == 2 else 31
        d.rectangle((left, 15, right, 16), fill="#b48e46")
        d.line((left, 15, right, 15), fill="#e5c573")
        if col in (1, 2):
            x = left if col == 1 else right
            d.line((x, 16, x, 24), fill="#d6af5d", width=2)
        if col in (3, 4):
            d.line((0, 22, 31, 22), fill="#dedbc9")
            for x in (1, 9, 17, 25):
                d.polygon([(x, 19), (x+3, 19), (x+6, 13), (x+3, 13)], fill="#675c42")
            if col == 4:
                d.line((8, 26, 8, 31), fill="#dedbc9")
                d.line((23, 26, 23, 31), fill="#dedbc9")
    elif col in (5, 6, 7, 8, 9, 10):
        # Restrained boarding queue, with authored alternatives rather than tinting tactile strips.
        if col in (5, 6, 9): d.line((8, 0, 8, 31 if col != 9 else 16), fill="#e9e4ce", width=2)
        if col in (5, 7, 10): d.line((23, 0, 23, 31 if col != 10 else 16), fill="#e9e4ce", width=2)
        if col in (8, 9, 10):
            d.polygon([(15, 7), (10, 13), (13, 13), (13, 20), (17, 20), (17, 13), (20, 13)], fill="#efe5b6")
    else:
        # Platform floor label divider, distinct from tactile cues and edge.
        d.line((5, 16, 26, 16), fill="#e9e4ce", width=2)
        d.line((5, 13, 5, 20), fill="#e9e4ce", width=2)
        d.line((26, 13, 26, 20), fill="#e9e4ce", width=2)
    return tile


def finish(arms):
    tile = Image.new("RGBA", (SIZE, SIZE))
    d = ImageDraw.Draw(tile)
    segments(d, arms, "#667678", 13, 18)
    segments(d, arms, "#819292", 14, 17)
    return tile


def wall(col):
    tile = Image.new("RGBA", (SIZE, SIZE))
    d = ImageDraw.Draw(tile)
    if col <= 4:
        color = "#b5c3bf" if col <= 2 else "#c9c4b0"
        d.rectangle((0, 0, 31, 31), fill=color)
        if col in (1, 2, 4):
            d.line((0, 31, 31, 31), fill="#879a98")
        if col in (2, 4):
            d.line((31, 0, 31, 31), fill="#879a98")
    elif col <= 7:
        d.rectangle((0, 17, 31, 31), fill="#6a7e7c")
        d.line((0, 17, 31, 17), fill="#9cad9f")
        if col in (6, 7):
            x = 0 if col == 6 else 31
            d.line((x, 17, x, 31), fill="#475d5f")
    else:
        color = "#9bae73" if col <= 9 else "#a08bb2"
        d.rectangle((0, 11, 31, 19), fill="#586c6e")
        d.rectangle((0, 11, 31, 16), fill=color)
        if col in (9, 11):
            d.rectangle((0, 11, 3, 19), fill="#61797a")
    return tile


def main():
    atlas = Image.new("RGBA", (COLS * SIZE, ROWS * SIZE))
    entries = []

    def put(x, y, label, kind, tile):
        atlas.paste(tile, (x * SIZE, y * SIZE))
        entries.append({"x": x, "y": y, "key": label, "kind": kind})

    ground = ["base", "variant_a", "variant_b", "variant_c", "variant_d", "horizontal_joint", "vertical_joint", "cross_joint"]
    for y, (material, rgb) in enumerate(COLORS):
        for x, suffix in enumerate(ground):
            put(x, y, f"{material}_{suffix}", TILE_WITH_WALKABLE_GROUND, slab(rgb, y, x))
    arms = ("EW", "NS", "NE", "ES", "SW", "WN", "NES", "ESW", "SWN", "WNE", "NESW")
    for x, dirs in enumerate((*arms, "")):
        put(x, 4, f"tactile_{dirs.lower() or 'warning'}", TACTILE, tactile(dirs))
    for x, label in enumerate(("setback", "setback_left_cap", "setback_right_cap", "platform_door_clearway", "platform_door_queue", "queue_pair", "queue_left", "queue_right", "board_arrow", "board_arrow_left", "board_arrow_right", "platform_stop_marker")):
        put(x, 5, label, PLATFORM_MARK, platform(x))
    for x, dirs in enumerate((*arms, "")):
        put(x, 6, f"flush_inlay_{dirs.lower() or 'isolated'}", INLAY, finish(dirs))
    for x, label in enumerate(("enamel_field", "enamel_horizontal_joint", "enamel_cross_joint", "limestone_wall_field", "limestone_wall_cross_joint", "plinth", "plinth_left_stop", "plinth_right_stop", "line2_wall_band", "line2_band_cap", "line10_wall_band", "line10_band_cap")):
        put(x, 7, label, WALL, wall(x))

    path = ROOT / "assets/art/tilesets"
    atlas.save(path / f"{NAME}.png", optimize=True)
    (path / f"{NAME}_index.json").write_text(json.dumps({
        "texture_size": [COLS*SIZE, ROWS*SIZE],
        "tile_size": [SIZE, SIZE], "margin": [0, 0], "spacing": [0, 0], "source_id": 0,
        "kinds": ["walkable opaque floor", "tactile overlay", "platform/queuing overlay", "flush inlay overlay", "wall finish"],
        "cells": entries
    }, indent=2) + "\n")
    tileset = ['[gd_resource type="TileSet" load_steps=3 format=3]', '',
               f'[ext_resource type="Texture2D" path="res://assets/art/tilesets/{NAME}.png" id="Finish"]', '',
               '[sub_resource type="TileSetAtlasSource" id="MetroFinishes"]', 'texture = ExtResource("Finish")',
               'texture_region_size = Vector2i(32, 32)']
    tileset.extend(f"{e['x']}:{e['y']}/0 = 0" for e in entries)
    tileset.extend(['', '[resource]', 'tile_size = Vector2i(32, 32)', 'sources/0 = SubResource("MetroFinishes")', ''])
    (ROOT / f"assets/tilesets/{NAME}.tres").write_text("\n".join(tileset))


if __name__ == "__main__":
    main()
