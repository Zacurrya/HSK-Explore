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
    # Closed metal construction, with horizontal panel joins rather than glass.
    for y, color in [(70,"#546267"), (79,"#697c80"), (99,"#849797"),
                     (117,"#8fa09b"), (149,"#879995"), (173,"#7d8f8e"),
                     (189,"#697879"), (195,"#526164")]:
        w.rectangle((0,y,639,199), color)
    for y, color in [(84,"#a6ad9e"), (116,"#677f81"), (117,"#9caaa0"),
                     (159,"#617477"), (160,"#95a39a"), (184,"#687779"),
                     (190,"#a2a49a"), (194,"#464f56")]:
        w.line((0,y,639,y), color)
    # Sheet panels, offset seams, joint bolts and small vents at floor level.
    for x in range(12,640,64):
        w.line((x,85,x,115), "#677d7e")
        w.line((x+1,85,x+1,115), "#a4b0a4")
        w.line((x+16,118,x+16,158), "#637a7b")
        w.line((x+17,118,x+17,158), "#a2aca1")
        w.line((x,161,x,181), "#62777a")
        for xx, yy in ((x+2,87),(x+2,113),(x+18,121),(x+18,155),(x+2,164),(x+2,179)):
            w.point((xx,yy), "#bcc0a6")
        if x % 128 > 40:
            w.rectangle((x+34,172,x+47,179),"#617375")
            for yy in range(174,179,2):
                w.line((x+35,yy,x+46,yy),"#485e65")
    # Low ceiling, deep top vignette, recesses for flush light bars.
    for y, color in [(0,"#242b38"),(24,"#2c3947"),(37,"#384652"),(46,"#49575e"),
                     (56,"#576c6e"),(65,"#6a7b79"),(74,"#434f53"),(80,"#303d47")]:
        c.rectangle((0,y,639,83),color)
    for y, color in [(32,"#384651"),(44,"#646f70"),(48,"#506265"),(61,"#89928a"),
                     (66,"#454b52"),(72,"#91998a"),(77,"#68716b"),(82,"#969b8e")]:
        c.line((0,y,639,y),color)
    for x in (160,268,378,487):
        c.polygon([(x-23,45),(x+25,45),(x+32,63),(x-28,63)],"#454f52")
        c.polygon([(x-19,49),(x+22,49),(x+27,60),(x-24,60)],"#a1a48b")
        c.rectangle((x-18,51,x+20,57),"#e1d8ae")
        c.line((x-17,52,x+20,52),"#fff1c2",2)
        c.line((x-22,61,x+28,61),"#627571")
    # Anthracite anti-slip rubber. The foreground is the cutaway skirt, not
    # walkable carpet. It screens the below-floor void without hiding feet.
    for y, color in [(196,"#465258"),(202,"#526069"),(211,"#5a6c73"),
                     (226,"#60747a"),(243,"#6c7e80"),(263,"#64777b"),
                     (274,"#465b66"),(279,"#313e49"),(287,"#222f3f"),
                     (300,"#1f2b39"),(328,"#202934"),(351,"#1c2533")]:
        f.rectangle((0,y,639,383),color)
    rng = random.Random(272)
    for y in range(200,268,3):
        for x in range(640):
            roll = rng.randrange(17)
            if roll in (0,1):
                f.point((x,y+(x%2)),"#788985" if roll else "#4f646d")
    for y, color in [(202,"#3e4d59"),(210,"#84918c"),(211,"#505c64"),
                     (270,"#a5a78f"),(272,"#76887d"),(277,"#283b47"),
                     (286,"#4d6266"),(296,"#293a49"),(303,"#354754"),(323,"#293643")]:
        f.line((0,y,639,y),color)
    for x in range(25,644,96):
        f.line((x+11,213,x-13,269),"#4c646c")
        f.line((x+12,213,x-12,269),"#7c8d86")
    # Three structural collars interrupt panel rhythm without opening a window.
    for x in (117,309,476):
        p.polygon([(x-16,0),(x+3,0),(x+11,47),(x+9,71),(x+6,83),
                   (x+6,190),(x+2,203),(x-8,203),(x-8,83),(x-4,73),(x-8,47)],"#475c65")
        p.line((x-14,0,x-6,47,x-2,73,x-6,84,x-6,194,x-10,205),"#778785",2)
        p.line((x+3,0,x+11,47,x+9,71,x+6,83,x+6,190,x+2,203),"#344751",2)
        p.line((x-10,205,x+2,205,x-13,267),"#718285",2)
        p.line((x+2,207,x-9,269),"#435762",2)
        for yy in (88,119,160,185):
            p.point((x,yy),"#b8b198")
    return wall, ceiling, floor, fittings


def thresholds():
    plane, terminal = surface(), surface()
    p = ImageDraw.Draw(plane)
    # Side-cut aircraft threshold: rubber bellows seal, insulated cabin interior
    # lining, warm floor transition. No apron or aircraft exterior is in view.
    p.polygon([(0,0),(82,0),(107,38),(112,77),(110,192),(96,225),(0,225)],"#333d49")
    for x in (88,96,104):
        p.line((x-20,0,x,43,x+5,78,x+2,189,x-7,207),"#56656a",2)
        p.line((x-23,0,x-3,43,x+2,78,x-1,189,x-11,207),"#273240",2)
    p.rounded_rectangle((-23,50,86,209),radius=22,fill="#68747a",outline="#8c8e82",width=2)
    p.rounded_rectangle((-20,56,79,208),radius=18,fill="#303946",outline="#b6ae92",width=2)
    p.rounded_rectangle((-19,62,71,204),radius=14,fill="#c5bba1",outline="#65675c",width=3)
    p.rectangle((0,128,63,201),"#aea18c")
    p.rectangle((1,69,63,83),"#efe0b8")
    p.rectangle((0,85,56,193),"#c6b99f")
    p.rectangle((27,112,32,185),"#aa9d85")
    p.line((29,114,29,177),"#ece0b8",2)
    p.rectangle((4,135,15,173),"#857e78")
    p.rectangle((5,138,12,171),"#aaa294")
    p.line((48,114,51,114,51,128),"#5c7775",2)
    p.polygon([(0,191),(70,191),(94,218),(80,237),(0,237)],"#77766e")
    p.polygon([(0,192),(68,192),(78,207),(0,207)],"#a9a28a")
    p.line((0,210,83,210),"#c0af82",2)
    p.line((0,217,89,217),"#4c5961",2)
    for x in range(2,77,6):
        p.line((x,211,x+2,219),"#9a9380")
    p.line((0,231,76,231,90,215),"#bba980",2)
    q = ImageDraw.Draw(terminal)
    q.polygon([(503,33),(639,26),(639,267),(553,267),(518,207),(519,78)],"#35464d")
    q.polygon([(527,60),(639,51),(639,256),(552,252),(537,211),(537,79)],"#84918a")
    q.polygon([(543,75),(639,65),(639,248),(562,242),(550,205),(549,92)],"#d9d0ae")
    q.polygon([(555,91),(639,80),(639,242),(568,232),(561,203),(561,103)],"#a39f8d")
    # Solid partitions ahead. All open-looking pixels end inside the terminal.
    q.polygon([(566,102),(639,93),(639,193),(571,198)],"#b2af99")
    q.polygon([(608,99),(639,96),(639,194),(608,196)],"#c2bda2")
    q.line((608,102,608,193),"#7e8980",2)
    for y in [130,167]: q.line((567,y,639,y-4),"#8b9586")
    q.polygon([(565,199),(639,193),(639,252),(552,243)],"#92998b")
    q.line((568,202,639,196),"#d4cba7",2)
    q.line((563,219,639,216),"#b8bea5")
    q.line((560,234,639,235),"#b1b7a0")
    q.line((551,251,639,260),"#adb099",2)
    q.rounded_rectangle((472,104,557,147),radius=4,fill="#273842",outline="#a3ab9a",width=1)
    q.line((480,142,548,142),"#516a69")
    q.rectangle((553,149,557,163),"#62877b")
    q.rectangle((554,151,556,156),"#9ebda1")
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
metadata/feet_bounds = Rect2(56, 213, 572, 55)

''' + "\n".join(layer_text) + '''
[node name="ArrivalsSign" type="Label" parent="."]
offset_left = 477.0
offset_top = 108.0
offset_right = 550.0
offset_bottom = 138.0
mouse_filter = 2
theme_override_colors/font_color = Color(0.92, 0.9, 0.76, 1)
theme_override_fonts/font = ExtResource("2")
theme_override_font_sizes/font_size = 10
text = "到达 · T2  →\\nARRIVALS"
horizontal_alignment = 1
vertical_alignment = 1
''')


if __name__ == "__main__":
    bake()
