"""Editor-time road rebuild. By default stage files; opt in to replacing the native scene."""
import argparse
import base64
from pathlib import Path
import random
import re
import struct

from PIL import Image, ImageDraw

BASE = Path(__file__).resolve().parents[2]
PART = Path("scenes/shared/road_stops/road_jingdezhen.tscn")
ART = Path("assets/art/tilesets/jingdezhen_wet_road.png")
SET = Path("assets/tilesets/jingdezhen_wet_road.tres")


def make_tiles():
    """Build 32 px road-material samples and transparent wet-detail tiles."""
    rand = random.Random(736)
    img = Image.new("RGBA", (512, 192))
    d = ImageDraw.Draw(img)
    def cell(tx, ty, fill):
        x, y = tx * 32, ty * 32
        d.rectangle((x, y, x + 31, y + 31), fill=fill)
        return x, y
    def grains(x, y, colors, count, extent=(0, 31)):
        for _ in range(count):
            cx, cy = x + rand.randrange(30), y + rand.randrange(*extent)
            d.line((cx, cy, min(x+31,cx+rand.randrange(4)), cy), fill=rand.choice(colors))
    for variant in range(4):
        # Tarmac variation matched across rows; directional clusters are not white noise.
        road = ["#3c4b54", "#3d4c55", "#40505a", "#3e4d57"][variant]
        colors = ["#465660", "#424f58", "#394851", "#4b5d67", "#37444c"]
        for band in range(4):
            tx = variant + 4*band
            x,y = cell(tx,0,road); grains(x,y,colors,48)
            if band==0:
                d.rectangle((x,y,x+31,y+2),fill="#252f35")
                d.line((x,y+3,x+31,y+3),fill="#697981")
                d.line((x,y+6,x+31,y+6),fill="#aaa79b",width=2)
            elif band==2:
                d.line((x,y+31,x+31,y+31),fill="#4c5d66")
                d.line((x,y+29,x+31,y+29),fill="#aeada0",width=2)
            elif band==3:
                d.line((x+2,y+15,x+27,y+15),fill="#ad9270",width=3)
                d.line((x+2,y+14,x+26,y+14),fill="#d3ba89")
                d.point((x+18,y+15),fill=road)
        # Pale slab, dark tile gutter, mossy verge, gravel shoulder.
        for family,(base,palette) in enumerate([
            ("#757976",["#626b69","#808783","#8c9085"]),
            ("#54605f",["#687673","#434e52","#7b8882"]),
            ("#4c6251",["#506c50","#566c4b","#62785a","#344e47"]),
            ("#56615d",["#4a595a","#6a7368","#728072"]),
        ]):
            x,y=cell(variant+4*family,1,base); grains(x,y,palette,67)
            if family==0:
                d.line((x,y+31,x+31,y+31),fill="#596562")
                d.line((x+31,y,x+31,y+31),fill="#5f6966")
                d.line((x,y+1,x+30,y+1),fill="#94988d")
            if family==1:
                d.rectangle((x,y+21,x+31,y+22),fill="#333f44")
                d.line((x,y+23,x+31,y+23),fill="#798987")
                if variant==0:
                    d.rectangle((x+5,y+10,x+26,y+20),fill="#374247",outline="#798684")
                    for dx in range(7,27,4):d.line((x+dx,y+12,x+dx,y+18),fill="#5e6d6d")
            if family==2:
                for _ in range(8):
                    a,b=x+rand.randrange(29),y+rand.randrange(29)
                    d.line((a,b,a+2,b-3),fill=rand.choice(palette),width=2)
            if family==3:
                d.line((x,y+29,x+31,y+29),fill="#3d4c4f",width=2)
    for k in range(8):
        x,y=k*32,64
        width=12+k%4*4; ox=x+(32-width)//2; oy=y+7+k%3
        pts=[(ox,oy+8),(ox+3,oy+4),(ox+width//2,oy+3),(ox+width-4,oy+1),(ox+width-1,oy+4),(ox+width-3,oy+9),(ox+3,oy+11)]
        d.polygon(pts,fill="#263d47")
        d.line((ox+3,oy+6,ox+width-4,oy+6),fill="#67818a")
        d.line((ox+7,oy+9,ox+width-3,oy+9),fill="#4b6770")
        d.point((ox+width-1,oy+5),fill="#89a0a2")
    for k in range(4):
        x,y=cell(k,3,"#8a8d84"); grains(x,y,["#747e7a","#979b92","#828d83"],30)
        d.rectangle((x,y+23,x+31,y+27),fill="#4e5e60")
        d.line((x,y+22,x+31,y+22),fill="#b2b8aa")
        d.line((x,y+30,x+31,y+30),fill="#677373")
    # Asphalt at the driveway: raised kerb and edge paint give way to a continuous apron.
    for k in range(4):
        x,y=cell(k+8,3,["#45535a","#415057","#42515a","#44545c"][k])
        grains(x,y,["#4c5d66","#3b4a50","#56686d"],44)
        d.line((x,y+1,x+31,y+1),fill="#53636a")
        if k in (1,2):
            d.line((x+(3 if k==1 else 21),y+5,x+(10 if k==1 else 28),y+5),fill="#b3ae9f",width=2)
    for k in range(4):
        x,y,k0=(k+4)*32,96,k%2
        d.rectangle((x,y+14,x+31,y+22),fill="#3a4b4a")
        d.rectangle((x+1,y+6,x+30,y+17),fill="#637271")
        d.line((x,y+5,x+31,y+5),fill="#899894",width=2)
        d.line((x+4,y+17,x+28,y+17),fill="#495d5b")
        if k0==0:
            d.rectangle((x+2,y+3,x+5,y+24),fill="#73807b")
            d.rectangle((x+3,y+5,x+4,y+15),fill="#a3aa99")
    for k in range(4):
        x,y=k*32,128
        d.rectangle((x+4,y+8,x+27,y+23),fill="#64716f")
        d.line((x+5,y+8,x+26,y+8),fill="#a7b2a5")
        d.rectangle((x+10,y+8,x+11,y+20),fill="#4b5b5c")
        d.rectangle((x+21,y+8,x+22,y+20),fill="#47595c")
    return img


def atlas():
    return """[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/art/tilesets/jingdezhen_wet_road.png" id="Art"]

[sub_resource type="TileSetAtlasSource" id="Atlas"]
texture = ExtResource("Art")
texture_region_size = Vector2i(32, 32)
""" + "".join(f"{x}:{y}/0 = 0\n" for y in range(6) for x in range(16)) + """
[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("Atlas")
"""


def layer(name, cells, depth, offset=(0,0)):
    data = bytearray(b"\0\0")
    for x,y,u,v in cells:
        data.extend(struct.pack("<6h",x,y,0,u,v,0))
    return f"""
[node name="{name}" type="TileMapLayer" parent="Environment"]
position = Vector2{offset}
z_index = {depth}
tile_set = ExtResource("WetRoad")
tile_map_data = PackedByteArray("{base64.b64encode(data).decode()}")
"""


def make_scene(original):
    # The backdrop (foothills, tree silhouettes, chimney and works) remains byte-identical.
    # On a second edit use a prior published version as input, not generated output.
    left=original.index('[node name="Verge48_263"')
    right=original.index('[node name="RainField"',left)
    layers=[]
    var=lambda x,y:(x*3+(x//3)+y*3)%4
    layers.append(layer("MeadowAndCut", [(x,y,8+var(x,y),1) for x in range(30) for y in (6,7,8,12)],-6))
    layers.append(layer("TwoLanePavement",[
        (x,y,(0 if y==9 else 8 if y==11 else (12 if x%3==1 else 4))+var(x,y),0)
        for x in range(30) for y in (9,10,11) if not (y==9 and 12<=x<24)
    ] + [(x,9,8+(1 if x==12 else 2 if x==23 else 0 if x%2 else 3),3) for x in range(12,24)],-5))
    layers.append(layer("RoadsideDrainage",[(x,8,4 if x in (2,9,27) else 5+x%3,1) for x in (*range(12),*range(24,30))]+[(x,12,4 if x in (5,16,25) else 5+x%3,1) for x in range(30)],-4))
    layers.append(layer("PavedPullOff",[(x,y,(0 if y==7 else 12)+var(x,y),1) for x in range(12,24) for y in (7,8)],-4))
    layers.append(layer("ShelterApron",[(x,6,var(x,6),3) for x in range(13,19)],-3))
    layers.append(layer("SetbackGuardrail",[(x,6,4+var(x,6),3) for x in (*range(12),*range(24,30))],-3,(0,8)))
    layers.append(layer("WetPuddles",[(1,10,0,2),(4,11,6,2),(9,9,4,2),(11,11,2,2),(14,8,3,2),(16,11,2,2),(18,9,5,2),(21,11,2,2),(23,9,7,2),(26,10,4,2),(28,11,1,2),(9,8,7,2),(15,7,5,2),(20,8,0,2)],-3))
    layers.append(layer("ParkingStops",[(13,7,0,4),(17,7,1,4),(19,7,2,4),(23,7,0,4)],-3))
    s=original[:left]+''.join(layers)+"""

[node name="ShelterContactShade" type="Polygon2D" parent="Environment"]
polygon = PackedVector2Array(417, 201, 606, 201, 611, 216, 401, 216)
color = Color(0.11, 0.15, 0.16, 0.58)
z_index = -2

[node name="TruckContactShade" type="Polygon2D" parent="Environment"]
polygon = PackedVector2Array(640, 220, 753, 220, 770, 238, 632, 239)
color = Color(0.13, 0.18, 0.19, 0.38)
z_index = -2

"""+original[right:]
    s=s.replace('[ext_resource type="TileSet" path="res://assets/tilesets/jingdezhen_rain_shelter.tres" id="ShelterTiles"]','[ext_resource type="TileSet" path="res://assets/tilesets/jingdezhen_rain_shelter.tres" id="ShelterTiles"]\n[ext_resource type="TileSet" path="res://assets/tilesets/jingdezhen_wet_road.tres" id="WetRoad"]')
    s=s.replace("position = Vector2(60, 272)","position = Vector2(60, 326)").replace("position = Vector2(500, 270)","position = Vector2(500, 250)").replace("position = Vector2(500, 286)","position = Vector2(500, 269)").replace("position = Vector2(870, 270)","position = Vector2(870, 326)")
    # Keep the building's multilevel façade and door art while moving their physical footprint north of the shoulder.
    a=s.index('[node name="ShelterDeck"');b=s.index('[node name="ShelterWalls"',a);s=s[:a]+s[b:]
    a=s.index('[node name="WetPuddles"',s.index('[node name="ShelterRoof"'));b=s.index('[node name="ShelterFascia"',a);s=s[:a]+s[b:]
    for name in ("ShelterWalls","ShelterRoof"):
        nd=f'[node name="{name}" type="TileMapLayer" parent="Environment"]'
        s=s.replace(nd,nd+'\nposition = Vector2(0, -38)')
    for p,q in [("448, 151","448, 113"),("455, 160","455, 122"),("500, 253","500, 215"),("294, 178","394, 171"),("357, 181","528, 172"),("638, 206","634, 160"),("702, 281","698, 235")]:
        s=s.replace(f'Vector2({p})',f'Vector2({q})')
    a=s.index('[node name="OpenShelterDoor"');b=s.index('[node name="ShelterDoor"',a)
    section=s[a:b]
    def raised(m):
        values=list(map(int,m[1].split(", ")))
        return "PackedVector2Array("+", ".join(str(x-38 if i%2 else x) for i,x in enumerate(values))+")"
    s=s[:a]+re.sub(r'PackedVector2Array\(([^)]+)\)',raised,section)+s[b:]
    a=s.index('[node name="RainField"');b=s.index('[node name="ShelterWalls"',a)
    s=s[:a]+'''[node name="RainField" type="Node2D" parent="Environment"]
z_index = 12
script = ExtResource("RainField")
world_bounds = Rect2(0, 0, 960, 416)
cover = Rect2(419, 90, 187, 129)
splash_bounds = Rect2(0, 255, 960, 145)

''' +s[b:]
    s=s.replace('[sub_resource type="RectangleShape2D" id="TruckShape"]','''[sub_resource type="RectangleShape2D" id="UpperCutShape"]
size = Vector2(960, 156)

[sub_resource type="RectangleShape2D" id="WestRailShape"]
size = Vector2(370, 14)

[sub_resource type="RectangleShape2D" id="EastRailShape"]
size = Vector2(180, 14)

[sub_resource type="RectangleShape2D" id="ShelterFootprint"]
size = Vector2(192, 54)

[sub_resource type="RectangleShape2D" id="BikeFootprint"]
size = Vector2(40, 10)

[sub_resource type="RectangleShape2D" id="TruckShape"]''')
    s+='''

[node name="UpperCut" type="StaticBody2D" parent="Collisions"]
position = Vector2(480, 78)

[node name="Shape" type="CollisionShape2D" parent="Collisions/UpperCut"]
shape = SubResource("UpperCutShape")

[node name="WestRail" type="StaticBody2D" parent="Collisions"]
position = Vector2(185, 217)

[node name="Shape" type="CollisionShape2D" parent="Collisions/WestRail"]
shape = SubResource("WestRailShape")

[node name="EastRail" type="StaticBody2D" parent="Collisions"]
position = Vector2(870, 217)

[node name="Shape" type="CollisionShape2D" parent="Collisions/EastRail"]
shape = SubResource("EastRailShape")

[node name="ShelterFootprint" type="StaticBody2D" parent="Collisions"]
position = Vector2(512, 180)

[node name="Shape" type="CollisionShape2D" parent="Collisions/ShelterFootprint"]
shape = SubResource("ShelterFootprint")

[node name="BikeAFootprint" type="StaticBody2D" parent="Collisions"]
position = Vector2(425, 233)

[node name="Shape" type="CollisionShape2D" parent="Collisions/BikeAFootprint"]
shape = SubResource("BikeFootprint")

[node name="BikeBFootprint" type="StaticBody2D" parent="Collisions"]
position = Vector2(560, 234)

[node name="Shape" type="CollisionShape2D" parent="Collisions/BikeBFootprint"]
shape = SubResource("BikeFootprint")
'''
    return s


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--out", type=Path, required=True)
    cli.add_argument("--source", type=Path, default=BASE/PART)
    cli.add_argument("--replace", action="store_true")
    a=cli.parse_args()
    for relative in (PART,ART,SET):
        f=a.out/relative
        if f.exists() and not a.replace:cli.error(f"{f} already exists; use a fresh output path")
        f.parent.mkdir(parents=True,exist_ok=True)
    scene=make_scene(a.source.read_text(encoding="utf-8"))
    (a.out/PART).write_text(scene,encoding="utf-8")
    (a.out/SET).write_text(atlas(),encoding="utf-8")
    make_tiles().save(a.out/ART)

if __name__=="__main__":
    main()
