"""Explicit editor-side authoring recipe for the connected Pingjiang boat reach."""
from pathlib import Path
import base64
import random
import struct

OUT = Path(__file__).resolve().parents[1] / 'scenes/chapter_03_suzhou/parts/pingjiang_lesson_reach.tscn'
rng = random.Random(1823)
out = ['[gd_scene format=3]', '',
       '[ext_resource type="TileSet" path="res://assets/tilesets/pingjiang_water.tres" id="Water"]',
       '[ext_resource type="TileSet" path="res://assets/tilesets/pingjiang_stone.tres" id="Stone"]',
       '[ext_resource type="Texture2D" path="res://assets/art/props/pingjiang.png" id="Paint"]',
       '', '[node name="Reach" type="Node2D"]', 'texture_filter = 1', '']

def layer(name, tiles, cells):
    # format 3 TileMapLayer: version 0, then signed grid/source/atlas/alternative.
    data = bytes(2) + b''.join(struct.pack('<6h', x,y,0,u,v,0) for x,y,u,v in cells)
    encoded = base64.b64encode(data).decode()
    out.extend([f'[node name="{name}" type="TileMapLayer" parent="."]',
                f'tile_map_data = PackedByteArray("{encoded}")',
                f'tile_set = ExtResource("{tiles}")', ''])

def painted(name, x, y, region, scale=1.0, flip=False):
    a,b,w,h = region
    out.extend([f'[node name="{name}" type="Sprite2D" parent="."]',
                f'position = Vector2({x:g}, {y:g})', f'scale = Vector2({scale:g}, {scale:g})',
                'centered = false', 'texture = ExtResource("Paint")',
                'flip_h = true' if flip else 'flip_h = false',
                'region_enabled = true', f'region_rect = Rect2({a}, {b}, {w}, {h})', ''])

# River remains continuous from mooring to landing. A few cut-away landing
# inlets break the straight banks; their head and jambs use the same slate.
far_inlets = [(17,21), (35,39), (53,58)]
near_inlets = [(25,29), (44,48)]
far_cut = {i for a,b in far_inlets for i in range(a,b)}
near_cut = {i for a,b in near_inlets for i in range(a,b)}
layer('River', 'Water', [(x,y,rng.randrange(4),0)
    for x in range(-12,84) for y in range(3,10)])
layer('Towpaths', 'Stone', [(x,y,0,(abs(x+y)%2)*2)
    for x in range(-12,84,4) for y in (2,9,11)])
# Residences remain original painted 2D art. Their feet sit against the quay.
for index,(x,cell,width,scale) in enumerate([
 (14,0,128,.88),(125,1,128,.88),(259,2,128,.92),(396,3,128,.94),
 (710,4,128,.93),(858,5,128,.91),(969,0,128,.94),(1277,1,128,.89),
 (1418,3,128,.91),(1512,4,128,.85),(1851,5,128,.96),(1980,2,128,.91),
 (2114,0,128,.89),(2230,3,128,.93),(2400,1,128,.99)]):
    painted(f'FarHouse{index}',x,132-160*scale,(cell*128,224,width,160),scale)
for index,x in enumerate((84,360,752,1070,1312,1642,2020,2336)):
    painted(f'PaintedWillow{index}',x,19 if index%2==0 else 28,(640,0,128,160),.66,index%2==1)
for index,x in enumerate((-56,707,1302,1864,2375)):
    painted(f'NearHouseReturn{index}',x,312,((index+2)%6*128,224,128,160),.88,index%2==1)
layer('OpenFarLandings', 'Water', [(x,3+r,rng.randrange(4),0) for x in far_cut for r in (0,-1)]
      + [(x,9,rng.randrange(4),0) for x in near_cut])
layer('FarGraniteBank', 'Stone', [(x,3,4+(x%2),0) for x in range(-12,84) if x not in far_cut])
layer('NearGraniteBank', 'Stone', [(x,9,4+(x%2),2) for x in range(-12,84) if x not in near_cut])
layer('LandingsAndReturns', 'Stone',
      [(x,3,6 if i==0 else 7,3) for a,b in far_inlets for i,x in enumerate((a-1,b))]
      + [(x,9,6 if i==0 else 7,3) for a,b in near_inlets for i,x in enumerate((a-1,b))]
      + [(x,2,4,4) for a,b in far_inlets for x in range(a,b)]
      + [(x,10,4,4) for a,b in near_inlets for x in range(a,b)])
OUT.write_text('\n'.join(out).rstrip()+'\n')
