#!/usr/bin/env python3
"""Explicit offline authoring tool. Writes PNGs and an editable Godot TileSet.
Artwork: python3 tools/author_jingdezhen_market.py
The optional --apply-layout fills the two *original* greybox maps once. It
refuses to overwrite the resulting TileMapLayers or change any gameplay nodes.
"""
from argparse import ArgumentParser
from base64 import b64encode
from pathlib import Path
import json
import random
import re
from struct import pack

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ATLAS_PATH = "assets/art/tilesets/jingdezhen_market.png"
KIT_PATH = "assets/tilesets/jingdezhen_market.tres"
PROPS_PATH = "assets/art/props/jingdezhen_workstations.png"
SCENES = ("ceramics_district", "porcelain_workshop")
UNIT = 32

atlas = Image.new("RGBA", (256, 256))
cells = {}


def tile(x, y, name, draw):
    image = Image.new("RGBA", (UNIT, UNIT))
    draw(ImageDraw.Draw(image))
    atlas.paste(image, (x * UNIT, y * UNIT))
    cells[name] = [x, y]


PAVEMENTS = {
    0: ("reclaimed_stone", "#535458", "#656468", "#57585c", "#696a6c"),
    1: ("workshop_brick", "#514747", "#695751", "#62504b", "#79675e"),
    2: ("porcelain_floor", "#5d6669", "#738184", "#68777b", "#839091"),
    3: ("clay_flagstone", "#65504a", "#886559", "#7c5b51", "#986e5e"),
    4: ("courtyard_brick", "#67413a", "#945c4e", "#875246", "#a26958"),
    5: ("wood_planks", "#553c37", "#74544b", "#6b4d44", "#8a6758"),
}


def paved(d, row, variant):
    _, joint, mid, low, high = PAVEMENTS[row]
    d.rectangle((0, 0, 31, 31), fill=joint)
    rng = random.Random(row * 199 + variant * 37)
    is_wood = row == 5
    depth = 8 if is_wood or row in (1, 4) else 16
    for yy in range(0, 32, depth):
        shift = 0 if is_wood or (yy // depth) % 2 == 0 else -8
        block = 32 if is_wood else 16
        for xx in range(shift, 32, block):
            # Continuous mortar geometry; the caps on each image edge are fixed.
            cut = xx < 0 or xx + block > 32
            fill = mid if cut else rng.choice((mid, mid, low))
            d.rectangle((xx + 1, yy + 1, xx + block - 1, yy + depth - 1), fill=fill)
            d.line((xx + 2, yy + 1, xx + block - 2, yy + 1), fill=mid if cut else high)
            if not cut:
                for _ in range(3):
                    ox = xx + rng.randint(3, block - 4)
                    oy = yy + rng.randint(3, depth - 2)
                    d.line((ox, oy, ox + rng.randrange(3), oy), fill=rng.choice((low, high)))


def edge(d, sides, inset=False):
    strips = {
        "N": (0, 0, 31, 3), "E": (28, 0, 31, 31),
        "S": (0, 28, 31, 31), "W": (0, 0, 3, 31),
    }
    if inset:
        x = 28 if "E" in sides else 0
        y = 28 if "S" in sides else 0
        d.rectangle((x, y, x + 3, y + 3), fill="#493a3c")
        d.point((x + 1, y + 1), fill="#aa8e76")
        return
    for side in sides:
        d.rectangle(strips[side], fill="#493a3c")
    for side in sides:
        lines = {
            "N": (0, 1, 31, 1), "E": (29, 0, 29, 31),
            "S": (0, 29, 31, 29), "W": (1, 0, 1, 31),
        }
        d.line(lines[side], fill="#aa8e76")


def facade(d, kind):
    for y in range(0, 32, 6):
        d.rectangle((0, y, 31, min(31, y + 5)), fill="#794e48" if y % 12 == 0 else "#6c4441")
        d.line((0, y, 31, y), fill="#583d3d")
        for x in range(0 if y % 12 == 0 else 5, 32, 10):
            d.line((x, y, x, min(31, y + 5)), fill="#573a3a")
    if kind in ("window", "loading"):
        d.rounded_rectangle((3, 3, 28, 30), 4, fill="#352e34", outline="#a7725c", width=2)
        d.rectangle((7, 10, 24, 26), fill="#506571" if kind == "window" else "#2c3036")
        for x in (7, 15, 24):
            d.line((x, 8, x, 27), fill="#372f36", width=2)
        d.line((7, 17, 24, 17), fill="#322b30", width=2)
        if kind == "window":
            d.line((9, 11, 12, 11), fill="#9fb1a9")
        else:
            d.line((8, 25, 23, 25), fill="#97816a")
    elif kind == "post":
        d.rectangle((10, 0, 22, 31), fill="#583b3a")
        d.rectangle((12, 0, 19, 30), fill="#946454")
        d.line((13, 0, 13, 30), fill="#ba8a6c")


def roof(d, kind):
    d.rectangle((0, 0, 31, 24), fill="#475258")
    for y in range(0, 24, 6):
        d.line((0, y, 31, y), fill="#31383d")
        for x in range(-3 if y % 12 == 0 else 0, 32, 6):
            d.line((x, y + 1, x + 2, y + 4), fill="#697778")
    d.rectangle((0, 23, 31, 27), fill="#292f35")
    d.line((0, 26, 31, 26), fill="#6b5b54")
    if kind == "left":
        d.rectangle((0, 0, 2, 27), fill="#2f353b")
    if kind == "right":
        d.rectangle((29, 0, 31, 27), fill="#2f353b")


def detail(d, kind):
    if kind in ("drain_h", "drain_v"):
        box = (2, 11, 29, 20) if kind == "drain_h" else (11, 2, 20, 29)
        d.rectangle(box, fill="#494545", outline="#2d2b2e")
        for p in range(4, 30, 4):
            pts = (p, 12, p, 19) if kind == "drain_h" else (12, p, 19, p)
            d.line(pts, fill="#645e59")
    elif kind == "threshold":
        d.rectangle((0, 10, 31, 22), fill="#433738")
        d.rectangle((0, 11, 31, 18), fill="#b39a7c")
        d.line((0, 18, 31, 18), fill="#826d5d")
    elif kind == "cobalt":
        d.rectangle((1, 12, 30, 18), fill="#d0cbad")
        d.line((0, 14, 31, 14), fill="#406583", width=2)
        for x in range(3, 32, 8):
            d.line((x, 13, x + 2, 17), fill="#597f96")
    elif kind == "gravel":
        rng = random.Random(4)
        for _ in range(38):
            x, y = rng.choices(range(2, 29), k=2)
            d.line((x, y, x + 1, y), fill=rng.choice(("#746961", "#95857a", "#494346")))


def chimney(d, top):
    # Two aligned cells form one capped, tapered factory smokestack.
    d.polygon([(10 if top else 8, 0), (21 if top else 23, 0),
               (23 if top else 26, 31), (8 if top else 5, 31)], fill="#845348")
    d.polygon([(17, 1), (21 if top else 23, 0), (23 if top else 26, 31),
               (18, 31)], fill="#563c3d")
    for y in range(5, 30, 6):
        d.line((11 if top else 8, y, 21 if top else 24, y), fill="#663e3d")
        d.point((14 if y % 12 == 5 else 16, y - 1), fill="#9a6752")
    if top:
        d.rectangle((7, 1, 24, 5), fill="#47393b")
        d.line((7, 1, 24, 1), fill="#ab8064")
    else:
        d.rectangle((3, 27, 28, 31), fill="#50383a")
        d.line((4, 27, 27, 27), fill="#9b6a53")


def pottery(d, x, y, w, height, tone):
    outline = "#4a3d3b"
    shadow, body, small = {
        "blue": ("#5a7f95", "#bfc9bd", "#ece2c8"),
        "clay": ("#8d6254", "#ce9c7b", "#e0b091"),
        "cream": ("#a6987e", "#dbcaad", "#f0e1c0"),
    }[tone]
    d.ellipse((x - 2, y + height - 6, x + w + 3, y + height + 1), fill="#5a443e")
    d.rounded_rectangle((x, y + 3, x + w, y + height), max(2, w // 4), fill=body, outline=outline)
    d.line((x + w - 2, y + 6, x + w - 2, y + height - 3), fill=shadow)
    d.ellipse((x, y, x + w, y + 6), fill=small, outline=outline)
    d.ellipse((x + 3, y + 2, x + w - 3, y + 4), fill=shadow)
    if tone == "blue":
        d.line([(x + 2, y + 9), (x + w // 2, y + 12), (x + w - 2, y + 9)], fill="#416b86")


def workstations():
    sheet = Image.new("RGBA", (288, 192))
    variants = ("MarketShelves", "PackingStall", "ThrowingBench", "DryingRack", "ToolBench", "DispatchCrates")
    for i, name in enumerate(variants):
        h = 96 if i < 2 else 64
        main = Image.new("RGBA", (96, h))
        d = ImageDraw.Draw(main)
        start = 20 if i < 2 else 14
        d.ellipse((3, h - 14, 91, h - 3), fill="#27212f68")
        d.rectangle((6, start + 16, 89, h - 12), fill="#463638")
        d.rectangle((10, start + 19, 85, h - 12), fill="#735045")
        d.rectangle((12, start + 22, 83, h - 18), outline="#9a6b52", width=2)
        d.polygon([(8, start), (87, start), (94, start + 21), (2, start + 21)], fill="#ba8a61")
        d.line((4, start + 22, 91, start + 22), fill="#513833", width=2)
        d.line((11, start + 3, 84, start + 3), fill="#dab18a")
        if i == 0:
            d.rectangle((12, 4, 83, 13), fill="#633d38")
            d.rectangle((10, 4, 14, start + 17), fill="#713e34")
            d.rectangle((81, 4, 85, start + 17), fill="#713e34")
            for x, y, w, ht, tone in ((17, 21, 14, 13, "blue"), (38, 18, 17, 18, "cream"), (65, 22, 13, 13, "blue")):
                pottery(d, x, y, w, ht, tone)
            for x in (22, 44, 66):
                pottery(d, x, 60, 10, 17, "blue")
        elif i in (1, 5):
            for x, y in ((17, start - 1), (39, start + 1), (64, start - 2)):
                d.rectangle((x, y, x + 15, y + 25), fill="#755440", outline="#4a3832")
                d.rectangle((x + 1, y - 3, x + 14, y + 7), fill="#ba9567", outline="#543e34")
                d.rectangle((x + 5, y + 12, x + 9, y + 19), fill="#ccc296")
        elif i == 2:
            d.ellipse((22, 14, 54, 40), fill="#505b61", outline="#393d42", width=2)
            d.ellipse((27, 17, 49, 35), outline="#95a2a2")
            pottery(d, 33, 13, 10, 17, "clay")
            d.rectangle((60, 24, 76, 35), fill="#735951", outline="#4b413d")
            d.line((60, 29, 77, 25), fill="#e5c9a2")
        elif i == 3:
            for x in (18, 36, 56, 72):
                pottery(d, x, 16, 10, 13, "clay")
            d.line((15, 38, 82, 38), fill="#cf9e75", width=2)
            for x in (18, 41, 64):
                pottery(d, x, 42, 11, 9, "cream")
        else:
            for y in (20, 25, 30):
                d.line((20, y, 53, y + 3), fill="#41454b", width=2)
                d.line((18, y, 29, y + 1), fill="#8b574c", width=2)
            pottery(d, 65, 20, 15, 16, "cream")
        sheet.paste(main, (i % 3 * 96, i // 3 * 96))
    sheet.save(ROOT / PROPS_PATH, optimize=True)
    return variants


def make_kit():
    for y, (family, *_colors) in PAVEMENTS.items():
        for v in range(4):
            tile(v, y, f"{family}_{v}", lambda d, y=y, v=v: paved(d, y, v))
    for i, side in enumerate(("N", "E", "S", "W", "NW", "NE", "SE", "SW")):
        tile(i, 6, f"curb_{side}", lambda d, side=side: edge(d, side))
    for i, side in enumerate(("NW", "NE", "SE", "SW")):
        tile(i, 7, f"curb_inner_{side}", lambda d, side=side: edge(d, side, True))
    for i, name in enumerate(("brick", "window", "loading", "post")):
        tile(4 + i, 0, f"facade_{name}", lambda d, name=name: facade(d, name))
    for i, name in enumerate(("left", "middle", "right")):
        tile(4 + i, 1, f"roof_{name}", lambda d, name=name: roof(d, name))
    for i, name in enumerate(("drain_h", "drain_v", "threshold", "cobalt", "gravel")):
        tile(4 + i % 4, 2 + i // 4, name, lambda d, name=name: detail(d, name))
    tile(7, 4, "factory_chimney_top", lambda d: chimney(d, True))
    tile(7, 5, "factory_chimney_base", lambda d: chimney(d, False))
    atlas.save(ROOT / ATLAS_PATH, optimize=True)
    tagged = "\n".join(f"{x}:{y}/0 = 0" for x, y in cells.values())
    (ROOT / KIT_PATH).write_text(
        '[gd_resource type="TileSet" load_steps=3 format=3]\n\n'
        f'[ext_resource type="Texture2D" path="res://{ATLAS_PATH}" id="JingdezhenArt"]\n\n'
        '[sub_resource type="TileSetAtlasSource" id="MarketCells"]\n'
        'texture = ExtResource("JingdezhenArt")\ntexture_region_size = Vector2i(32, 32)\n'
        + tagged + '\n\n[resource]\ntile_size = Vector2i(32, 32)\nsources/0 = SubResource("MarketCells")\n'
    )
    index = {"cell_px": 32, "margin_px": 0, "spacing_px": 0, "columns": 8, "rows": 8, "cells": cells}
    (ROOT / ATLAS_PATH).with_suffix(".json").write_text(json.dumps(index, indent=2) + "\n")


def packed_tilemap(name, points):
    data = bytearray(pack("<h", 0))
    for (x, y), (u, v) in sorted(points.items()):
        data.extend(pack("<hhhhhh", x, y, 0, u, v, 0))
    return (
        f'[node name="{name}" type="TileMapLayer" parent="Environment"]\n'
        f'tile_map_data = PackedByteArray("{b64encode(data).decode()}")\n'
        'tile_set = ExtResource("JingdezhenKit")\n\n'
    )


def author(scene, prop_names):
    path = ROOT / f"scenes/chapter_06_jingdezhen/{scene}.tscn"
    scene_text = path.read_text()
    if 'name="LocalPaving"' in scene_text:
        raise ValueError(f"{scene} already has a native Jingdezhen layout; edit it directly in Godot")
    market = scene == "ceramics_district"
    dimensions = tuple(int(re.search(fr'metadata/world_{axis} = (\d+)', scene_text)[1]) // UNIT for axis in ("width", "height"))
    w, h = dimensions
    walk = set()
    fixture_offsets = []
    sections = re.split(r'(?=^\[node name=)', scene_text, flags=re.M)
    for i, section in enumerate(sections[1:], 1):
        node = re.match(r'\[node name="([^"]+)" type="ColorRect" parent="Environment"\]', section)
        if not node:
            continue
        name = node[1]
        if name.startswith(("Floor", "Fixture")) or name == "Ground":
            x1, y1, x2, y2 = (int(float(re.search(fr'offset_{k} = (\d+(?:\.\d+)?)', section)[1])) for k in ("left","top","right","bottom"))
            if name.startswith("Floor"):
                walk.update((x, y) for x in range(x1 // UNIT, x2 // UNIT) for y in range(y1 // UNIT, y2 // UNIT))
            if name.startswith("Fixture"):
                fixture_offsets.append((x1, y1, x2, y2))
            header, rest = section.split("\n", 1)
            sections[i] = f"{header}\nvisible = false\n{rest}"
    scene_text = "".join(sections)
    prop_first = 0 if market else 2
    fixture_cells = {
        (x, y) for x1, y1, x2, y2 in fixture_offsets
        for x in range(x1 // UNIT, x2 // UNIT) for y in range(y1 // UNIT, y2 // UNIT)
    }
    ext = (
        f'[ext_resource type="TileSet" path="res://{KIT_PATH}" id="JingdezhenKit"]\n'
        f'[ext_resource type="Texture2D" path="res://{PROPS_PATH}" id="JingdezhenFixtures"]\n\n'
    )
    scene_text = scene_text.replace("[sub_resource ", ext + "[sub_resource ", 1)
    prop_regions = ""
    prop_nodes = ""
    for i, (x1, y1, x2, y2) in enumerate(fixture_offsets):
        n = prop_first + i
        prop_regions += (
            f'[sub_resource type="AtlasTexture" id="JingdezhenProp{i}"]\n'
            'atlas = ExtResource("JingdezhenFixtures")\n'
            f'region = Rect2({n % 3 * 96}, {n // 3 * 96}, 96, {y2-y1})\n\n'
        )
        prop_nodes += (
            f'[node name="{prop_names[n]}" type="TextureRect" parent="Environment"]\n'
            f'offset_left = {x1}.0\noffset_top = {y1}.0\noffset_right = {x2}.0\noffset_bottom = {y2}.0\n'
            f'mouse_filter = 2\ntexture = SubResource("JingdezhenProp{i}")\nexpand_mode = 1\n\n'
        )
    scene_text = scene_text.replace("[node ", prop_regions + "[node ", 1)
    scene_text = re.sub(r"load_steps=(\d+)", lambda m: f"load_steps={int(m[1]) + 2 + len(fixture_offsets)}", scene_text, count=1)

    grounds, edges, structures = {}, {}, {}
    directions = {"N": (0, -1), "E": (1, 0), "S": (0, 1), "W": (-1, 0)}
    for yy in range(h):
        for xx in range(w):
            at = xx, yy
            if at in walk:
                if market:
                    family = 4 if yy < 8 or yy >= 16 else 0
                    if 11 <= xx <= 18 and 9 <= yy < 14:
                        family = 1
                else:
                    family = 2 if yy < 8 else 5 if yy >= 16 else 1
                    if 11 <= xx <= 18 and 10 <= yy < 13:
                        family = 3
                sides = "".join(k for k, (dx, dy) in directions.items() if (xx + dx, yy + dy) not in walk)
                if "NS" not in sides and sides in ("N", "E", "S", "W", "NE", "NW", "ES", "SW"):
                    edges[at] = cells[f"curb_{'SE' if sides == 'ES' else sides}"]
                elif not sides:
                    for label, dx, dy in (("NW",-1,-1),("NE",1,-1),("SE",1,1),("SW",-1,1)):
                        if (xx + dx, yy + dy) not in walk:
                            edges[at] = cells[f"curb_inner_{label}"]
                            break
                if market and ((yy == 10 and xx in (10, 19)) or (yy == 19 and xx in (8, 21))):
                    edges[at] = cells["drain_h"]
                if not market and yy == 5 and 10 <= xx <= 19:
                    edges[at] = cells["cobalt"]
                if not market and yy == 13 and xx in (6, 13, 21, 25):
                    edges[at] = cells["threshold"]
            else:
                family = 3 if market else 1
                # Paint cladding along the solid edges, never across walkable gaps.
                touches_path = (xx, yy + 1) in walk
                underneath = (xx, yy + 2) in walk
                if at in fixture_cells:
                    pass  # The authored fixture texture represents this footprint.
                elif touches_path:
                    style = "post" if xx % 5 == 2 else "loading" if xx % 5 == 1 and not market else "window" if xx % 2 else "brick"
                    structures[at] = cells[f"facade_{style}"]
                elif underneath:
                    left = (xx - 1, yy + 2) in walk
                    right = (xx + 1, yy + 2) in walk
                    structures[at] = cells[f"roof_{'middle' if left and right else 'left' if right else 'right'}"]
            rng = random.Random(120011 * xx + 9029 * yy + family)
            grounds[at] = [rng.choice((0, 0, 1, 2, 3)), family]
    layers = packed_tilemap("LocalPaving", grounds) + packed_tilemap("PavingEdges", edges) + packed_tilemap("FactoryWalls", structures)
    if market:
        layers += packed_tilemap("FactoryChimney", {(19, 0): cells["factory_chimney_top"], (19, 1): cells["factory_chimney_base"]})
    layers += prop_nodes
    scene_text = scene_text.replace('[node name="LocationLabel"', layers + '[node name="LocationLabel"', 1)
    labels = {
        "Ceramics district and delivery street  |  GREYBOX": "Taoxichuan-inspired ceramics district",
        "Workshop, office and dispatch  |  GREYBOX": "Porcelain workshop and dispatch",
        "West lane": "Porcelain stalls", "East lane": "Loading lane",
        "Upper street": "Factory street", "Courtyard": "Market courtyard", "Cross lane": "Workshop lane",
        "Upper room west": "Throwing room", "Upper room east": "Drying room",
        "Lower room west": "Tool benches", "Lower room east": "Dispatch office",
        "Central corridor": "Packing hall",
    }
    for old, new in labels.items():
        scene_text = scene_text.replace(f'text = "{old}"', f'text = "{new}"')
    for old, new in (("Previous","Station" if market else "Market"), ("Next","Workshop" if market else "Showroom")):
        scene_text = scene_text.replace(f'text = "{old}"', f'text = "{new}"')
    if market:
        # Original West Lane and Upper Street labels occupy the same coordinates.
        scene_text = scene_text.replace(
            '[node name="Zone2" type="Label" parent="Environment"]\noffset_left = 72.0',
            '[node name="Zone2" type="Label" parent="Environment"]\noffset_left = 352.0',
            1,
        )
    path.write_text(scene_text)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--apply-layout", action="store_true")
    args = parser.parse_args()
    make_kit()
    props = workstations()
    if args.apply_layout:
        for scene in SCENES:
            author(scene, props)
