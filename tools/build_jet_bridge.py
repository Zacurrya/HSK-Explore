#!/usr/bin/env python3
"""Offline source for Pudong's sealed bridge; native Godot 32 px atlas and layers.

Run from any directory with Pillow installed. The four paint layers can also be
edited in Godot directly; review changes before rebuilding this handoff scene.
"""
import base64
from pathlib import Path
import random
import struct

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SIZE = (640, 384)
CELL = 32


def surface():
    return Image.new("RGBA", SIZE)


def architecture():
    wall, ceiling, floor, fittings = (surface() for _ in range(4))
    w, c, f, p = map(ImageDraw.Draw, (wall, ceiling, floor, fittings))
    # Matte warm-grey laminate over an insulated steel shell, no reflective
    # glass or apron art. Slightly varying panels prevent a single flat strip.
    w.rectangle((0,127,639,211),"#a8a49a")
    for x in range(0,640,57):
        tone = ("#a39f95","#aeaa9e","#a9a598","#a7a398")[x//57%4]
        w.rectangle((x,137,x+56,189),tone)
        w.line((x,137,x,188),"#88867f")
        w.line((x+1,137,x+1,188),"#b8b4a6")
        for y in (142,184):
            w.point((x+4,y),"#706f69")
    w.rectangle((0,189,639,205),"#8a8880")
    w.line((0,189,639,189),"#74736c")
    w.line((0,191,639,191),"#a8a194")
    w.line((0,202,639,202),"#bbb2a2")
    w.rectangle((0,205,639,211),"#5c5e58")
    for x in (199,376,471):
        w.rectangle((x,195,x+14,199),"#6c6b63")
        for xx in range(x+2,x+13,3):
            w.line((xx,196,xx,198),"#474b45")
    # The actual clear floor-to-ceiling area is about 1.4 avatar heights,
    # not a double-height terminal hall. The part above is cutaway roof.
    for y,col in [(0,"#353737"),(58,"#383b39"),(92,"#3d403d"),
                  (107,"#4b4e48"),(116,"#696b60"),(126,"#7a7a6c"),
                  (132,"#585a53"),(135,"#706f65")]:
        c.rectangle((0,y,639,137),col)
    for y,col in [(104,"#51554d"),(114,"#3e423d"),(122,"#7a7b6d"),(132,"#4e514a")]:
        c.line((0,y,639,y),col)
    for x in (157,271,387,501):
        c.rectangle((x-18,118,x+18,129),"#4c4d45")
        c.rounded_rectangle((x-15,120,x+15,126),radius=2,fill="#d8ceb0")
        c.line((x-14,121,x+14,121),"#e7dec2")
    # Nonslip charcoal rubber, one walking aisle with room to pass.
    for y,col in [(209,"#62645d"),(216,"#75766c"),(232,"#7c7b71"),
                  (247,"#6f7067"),(257,"#5d6059"),(262,"#474c45"),
                  (268,"#393d38"),(280,"#333732"),(312,"#303531")]:
        f.rectangle((0,y,639,383),col)
    rng=random.Random(272)
    for y in range(211,259,3):
        for x in range(640):
            n=rng.randrange(21)
            if n in (0,1):
                f.point((x,y+(x%2)),"#88887b" if n else "#64675e")
    for y,col in [(213,"#9a998a"),(253,"#8c8c7a"),(259,"#464c45"),
                  (263,"#66675b"),(270,"#464a40"),(284,"#44463d")]:
        f.line((0,y,639,y),col)
    for x in range(22,640,92):
        f.line((x+8,215,x-6,257),"#666b61")
        f.line((x+9,215,x-5,257),"#898b7e")
    # Small expansion strips meet the roof soffit, not giant support arches.
    for x in (122,316,477):
        p.polygon([(x-10,111),(x+2,111),(x+7,132),(x+5,203),(x+1,212),(x-6,212),
                   (x-3,204),(x-3,135)],"#6b6a61")
        p.line((x-8,112,x-1,135,x-1,204,x-5,211),"#a6a393")
        p.line((x+7,132,x+5,203,x+1,212),"#565950")
        p.line((x+1,212,x-9,255),"#60645a")
        p.line((x-1,211,x-12,255),"#969781")
    return wall, ceiling, floor, fittings


def thresholds():
    plane, terminal = surface(), surface()
    p = ImageDraw.Draw(plane)
    # Plain aircraft-side seal, a short warm interior glimpse, and flush sill.
    p.rectangle((0,128,87,209),"#545750")
    for x in (75,81,87):
        p.line((x-4,127,x,140,x,202,x-4,211),"#434942",2)
        p.line((x-2,128,x+2,141,x+2,202,x-2,211),"#76796d",1)
    p.rounded_rectangle((-12,136,73,211),radius=10,fill="#686b60",outline="#a29e8b",width=2)
    p.rounded_rectangle((-10,140,67,208),radius=8,fill="#bab09b",outline="#4f5449",width=2)
    p.rectangle((0,148,56,158),"#d5c8ac")
    p.rectangle((0,159,58,202),"#b3a995")
    p.line((19,163,19,198),"#a69884",2)
    p.line((43,162,43,197),"#9c8e7c")
    p.rectangle((46,174,49,181),"#726d61")
    p.polygon([(0,203),(65,203),(82,221),(74,230),(0,230)],"#8e8977")
    p.line((0,211,74,211),"#bfb295")
    p.line((0,218,79,218),"#6c6e64")
    for x in range(2,74,6):
        p.line((x,213,x+2,220),"#75776a")

    # A flat, conventional frame at the terminal. The opening stays opaque
    # to the exterior and uses no 3D model, fake depth bevel, or oversized trim.
    q = ImageDraw.Draw(terminal)
    q.rectangle((565,142,639,212),"#6a6c64")
    q.rectangle((568,145,639,210),"#b5af9c")
    q.rectangle((573,149,639,210),"#7b7a6e")
    q.rectangle((576,152,639,208),"#b5ad9a")
    q.rectangle((605,153,639,209),"#a6a08e")
    q.line((605,154,605,207),"#858574")
    q.line((576,177,639,177),"#9b9483")
    q.rectangle((571,209,639,219),"#898879")
    q.line((571,212,639,212),"#b2aa93")
    q.line((573,219,639,219),"#686b5f")
    q.rounded_rectangle((520,128,577,151),radius=2,fill="#4c514a")
    q.line((522,149,575,149),"#6f7360")
    return plane, terminal


def bake():
    tiles = []
    indices = {}
    layer_text = []
    for name, image in zip(("SealedPanels", "CeilingLights", "AntiSlipFloor",
                            "ExpansionCollars", "Fuselage_4x6", "TerminalThreshold"),
                           (*architecture(), *thresholds())):
        layer = bytearray(b"\0\0")  # Godot TileMapLayer map format version 0
        for y in range(SIZE[1]//CELL):
            for x in range(SIZE[0]//CELL):
                tile = image.crop((CELL*x,CELL*y,CELL*(x+1),CELL*(y+1)))
                if tile.getbbox() is None:
                    continue
                key = tile.tobytes()
                if key not in indices:
                    indices[key] = len(tiles)
                    tiles.append(tile)
                i = indices[key]
                layer.extend(struct.pack("<hhhhhh", x,y,0,i%16,i//16,0))
        layer_text.append(f'''[node name="{name}" type="TileMapLayer" parent="."]
texture_filter = 1
tile_map_data = PackedByteArray("{base64.b64encode(layer).decode()}")
tile_set = ExtResource("1")
collision_enabled = false
''')
    atlas = Image.new("RGBA", (16*CELL, ((len(tiles)+15)//16)*CELL))
    for i, tile in enumerate(tiles):
        atlas.paste(tile, ((i%16)*CELL,(i//16)*CELL))
    atlas.save(ROOT/"assets/art/tilesets/pudong_jet_bridge.png", optimize=True)
    entries = "\n".join(f"{i%16}:{i//16}/0 = 0" for i in range(len(tiles)))
    (ROOT/"assets/tilesets/pudong_jet_bridge.tres").write_text(f'''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/art/tilesets/pudong_jet_bridge.png" id="1"]

[sub_resource type="TileSetAtlasSource" id="Atlas"]
texture = ExtResource("1")
texture_region_size = Vector2i(32, 32)
{entries}

[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("Atlas")
''')
    (ROOT/"scenes/chapter_01_arrival/parts/t2_jet_bridge.tscn").write_text('''[gd_scene format=4]

[ext_resource type="TileSet" path="res://assets/tilesets/pudong_jet_bridge.tres" id="1"]
[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="2"]

[node name="JetBridge" type="Node2D"]
texture_filter = 1
metadata/feet_bounds = Rect2(56, 213, 572, 42)

''' + "\n".join(layer_text) + '''
[node name="ArrivalsSign" type="Label" parent="."]
offset_left = 520.0
offset_top = 127.0
offset_right = 577.0
offset_bottom = 151.0
mouse_filter = 2
theme_override_colors/font_color = Color(0.92, 0.9, 0.76, 1)
theme_override_fonts/font = ExtResource("2")
theme_override_font_sizes/font_size = 8
text = "到达 T2 →\\nARRIVALS"
horizontal_alignment = 1
vertical_alignment = 1
''')


if __name__ == "__main__":
    bake()
