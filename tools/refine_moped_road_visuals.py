"""Explicit native road-art repair: build the 32px Wuhan taper atlas and two
physical destination signs. Existing hand-authored road scene edits are
preserved; the terrain patch is applied only to cells 30–33, rows 6–10.
Run from any directory; never runs during gameplay.
"""
from pathlib import Path
import base64
import re
import struct
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
atlas = Image.open(ROOT / 'assets/art/tilesets/wuhan_galleries.png').convert('RGBA')
# Four columns of five reusable native 32x32 cells, retaining the original
# speckled asphalt, grass and alternating paving textures with a gentle taper.
out = Image.new('RGBA', (128, 160))
for x in range(128):
    shift = round(32 * max(0, x-64) / 63)
    world_x = 960 + x
    for y in range(160):
        world_y = y + 192
        if world_y < 224 - shift or 320 - shift <= world_y < 352 - shift:
            tile = (6 + ((world_x // 32 + (world_y + shift) // 32) % 2), 1)
            iy = (world_y + shift) % 32
        elif world_y < 320 - shift:
            tile, iy = (0, 3), world_y % 32
        else:
            tile, iy = (2, 3), world_y % 32
        out.putpixel((x, y), atlas.getpixel((tile[0] * 32 + x % 32, tile[1] * 32 + iy)))
# Same 24px x 2px road dash as source, sloped to follow the road's center.
for x in (*range(4, 28), *range(100, 124)):
    stripe_y = 111 - round(64 * (x + 32) / 160)
    for dy in range(2):
        out.putpixel((x, stripe_y + dy), atlas.getpixel((32 + 8, 3*32 + 15 + dy)))
out.save(ROOT / 'assets/art/tilesets/wuhan_road_bend.png')

tileset = ROOT / 'assets/tilesets/wuhan_galleries.tres'
s = tileset.read_text()
if 'id="RoadBend"' not in s:
    s = s.replace('[sub_resource type="TileSetAtlasSource" id="Atlas"]',
        '[ext_resource type="Texture2D" path="res://assets/art/tilesets/wuhan_road_bend.png" id="RoadBend"]\n\n[sub_resource type="TileSetAtlasSource" id="Atlas"]')
    sub = '[sub_resource type="TileSetAtlasSource" id="RoadBendAtlas"]\ntexture = ExtResource("RoadBend")\ntexture_region_size = Vector2i(32, 32)\n'
    sub += ''.join(f'{x}:{y}/0 = 0\n' for y in range(5) for x in range(4))
    s = s.replace('[resource]', sub+'\n[resource]') + 'sources/1 = SubResource("RoadBendAtlas")\n'
    tileset.write_text(s)

scene = ROOT / 'scenes/shared/road_stops/road_wuhan.tscn'
s = scene.read_text()
match = re.search(r'(?<=PackedByteArray\(")([^"]+)', s)
raw = base64.b64decode(match[0])
cells = list(struct.iter_unpack('<6h', raw[2:]))
cells = [(x, y, 1, x-30, y-6, 0) if 30<=x<=33 and 6<=y<=10 else c for c in cells for x,y in [c[:2]]]
s = s[:match.start()] + base64.b64encode(raw[:2]+b''.join(struct.pack('<6h',*c) for c in cells)).decode() + s[match.end():]
scene.write_text(s)

# Lettering uses the small hand-drawn 3×5 uppercase alphabet, not a modern
# high-resolution UI overlay. Proper place names are English-only signage.
glyphs = {
'A':('010','101','111','101','101'),'G':('111','100','101','101','111'),
'H':('101','101','111','101','101'),'N':('101','111','111','111','101'),
'O':('111','101','101','101','111'),'S':('111','100','111','001','111'),
'U':('101','101','101','101','111'),'Z':('111','001','010','100','111'),
}
for name, word in [('hangzhou','HANGZHOU'), ('huangshan','HUANGSHAN')]:
    im = Image.new('RGBA',(52,29))
    d = ImageDraw.Draw(im)
    d.rectangle((4,11,7,27), fill='#31463e')
    d.rectangle((45,11,48,27), fill='#31463e')
    d.line((5,13,5,26), fill='#8b9d82')
    d.line((46,13,46,26), fill='#8b9d82')
    d.rectangle((0,0,51,15), fill='#253a3c')
    d.rectangle((1,1,50,14), fill='#e0d3a3')
    d.rectangle((2,2,49,13), fill='#3e6861')
    d.line((3,3,48,3), fill='#60877b')
    x=(52-(4*len(word)-1))//2
    for ch in word:
        for yy,line in enumerate(glyphs[ch]):
            for xx,b in enumerate(line):
                if b=='1': d.point((x+xx,6+yy),fill='#f2e4be')
        x+=4
    path = ROOT / f'assets/art/props/road_{name}_destination.png'
    im.save(path)
    p = ROOT / f'scenes/shared/road_stops/road_{name}.tscn'
    st = p.read_text()
    if 'id="DestinationSign"' not in st:
        st=st.replace('[node name="road_',f'[ext_resource type="Texture2D" path="res://assets/art/props/road_{name}_destination.png" id="DestinationSign"]\n\n[node name="road_',1)
        st += '\n[node name="DestinationSign" type="Sprite2D" parent="Environment"]\nposition = Vector2(910, 207)\ntexture = ExtResource("DestinationSign")\n'
    p.write_text(st)
