"""Stage the native road layout and matching 32-pixel terrain, never regenerate in-game."""
import argparse
import base64
from pathlib import Path
import random
import struct

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ROAD = "scenes/shared/road_stops/road_jingdezhen.tscn"
ART = "assets/art/tilesets/jingdezhen_wet_road.png"
TILESET = "assets/tilesets/jingdezhen_wet_road.tres"


def terrain(path):
    rng = random.Random(1806)
    a = Image.new("RGBA", (512, 192))
    brush = ImageDraw.Draw(a)

    def rect(tx, ty, xy, tint):
        x0,y0,x1,y1 = xy
        brush.rectangle((32*tx+x0,32*ty+y0,32*tx+x1,32*ty+y1),fill=tint)

    def chips(tx,ty, palette, count=48, y0=2,y1=29):
        for _ in range(count):
            x,y = rng.randrange(31),rng.randrange(y0,y1+1)
            rect(tx,ty,(x,y,min(31,x+rng.choice([0,1,2,2,3])),y),rng.choice(palette))

    # Thin streaks parallel to the road show wheel-polished damp aggregate rather than confetti.
    asphalt = ["#31454e","#30444d","#32464e","#31454d"]
    chips_a = ["#354a52","#3c5158","#304047","#3e535a","#2d4048"]
    for v in range(4):
        for strip in range(4):
            x=v+4*strip
            rect(x,0,(0,0,31,31),asphalt[v]);chips(x,0,chips_a,60)
            for n in range(4):
                gx,gy=rng.randrange(18),rng.randrange(5,29)
                rect(x,0,(gx,gy,gx+8+v,gy),"#3b5058")
            if strip==0:
                rect(x,0,(0,0,31,2),"#203138")
                rect(x,0,(0,4,31,4),"#708684")
                rect(x,0,(0,7,31,7),"#a29f8d")
            elif strip==2:
                rect(x,0,(0,26,31,26),"#969987")
                rect(x,0,(0,30,31,31),"#1e3438")
            elif strip==3:
                rect(x,0,(2,13,28,14),"#9b8360")
                rect(x,0,(3,12,27,12),"#c6a874")
                rect(x,0,(12,13,14,13),"#786f56")

        mat=[
           ("#515e5c",["#67736b","#485659","#758176","#566662"]),
           ("#35494c",["#596c6c","#466063","#31464a","#4a6161"]),
           ("#334841",["#455e4c","#30493f","#435748","#61715a"]),
           ("#455759",["#647570","#526460","#3d4f50","#61736b"]),
        ]
        for i,(base,shades) in enumerate(mat):
            q=v+i*4
            rect(q,1,(0,0,31,31),base);chips(q,1,shades,62 if i==2 else 47)
            if i==0:
                rect(q,1,(0,0,31,0),"#78817a")
                rect(q,1,(0,30,31,31),"#405351")
                rect(q,1,(31,1,31,29),"#4b5e59")
            if i==1:
                rect(q,1,(0,21,31,22),"#263a41")
                rect(q,1,(0,23,31,23),"#647c7b")
                if v==0:
                    rect(q,1,(4,9,24,20),"#737e74")
                    rect(q,1,(5,10,23,19),"#253841")
                    for n in range(7,24,4):rect(q,1,(n,11,n,18),"#5d6d69")
            if i==2:
                for _ in range(12):
                    cx,cy=rng.randrange(28),rng.randrange(3,31)
                    rect(q,1,(cx,cy-1,cx+1,cy),rng.choice(shades))
            if i==3:
                rect(q,1,(0,30,31,30),"#586966")
                rect(q,1,(0,31,31,31),"#2c4247")

    for v in range(8):
        x,y=32*v,64
        width=13+v%4*4
        left=(32-width)//2
        pts=[(left,17),(left+3,12),(left+width//2,11),(left+width-4,9),(left+width-1,12),(left+width-3,18),(left+4,21)]
        brush.polygon([(x+px,y+py) for px,py in pts],fill="#213941")
        rect(v,2,(left+3,16,left+width-4,16),"#536e76")
        rect(v,2,(left+5,19,left+width-5,19),"#435e64")
        rect(v,2,(left+width-4,13,left+width-2,13),"#859493")
    for v in range(4):
        rect(v,3,(0,0,31,31),"#6a7065");chips(v,3,["#7e8375","#697b72","#727970","#888572"],35)
        rect(v,3,(0,23,31,25),"#394d4d")
        rect(v,3,(0,22,31,22),"#a2987e")
        rect(v,3,(0,30,31,31),"#596c64")
        x=v+8
        rect(x,3,(0,0,31,31),asphalt[v]);chips(x,3,chips_a,54)
        # The end of the driveway fades into the same dark aggregate, rather
        # than painting a brighter rectangle right across the traffic lane.
        for y in range(0,5):
            for q in range(32):
                if rng.random() > y*.14:
                    rect(x,3,(q,y,q,y),rng.choice(["#3a4f54","#40545a","#3e5055"]))
        if v in (1,2):
            rect(x,3,(4 if v==1 else 21,5,11 if v==1 else 28,5),"#a6a28d")
    for v in range(4):
        rect(v,4,(3,7,27,11),"#263a42")
        rect(v,4,(3,6,27,7),"#707d74")
        rect(v,4,(4,5,26,5),"#999781")
        if v==1:rect(v,4,(7,6,13,6),"#a88856")
    a.save(path)


def tileset():
    return '''[gd_resource type="TileSet" format=3]
[ext_resource type="Texture2D" path="res://assets/art/tilesets/jingdezhen_wet_road.png" id="Art"]

[sub_resource type="TileSetAtlasSource" id="Atlas"]
texture = ExtResource("Art")
texture_region_size = Vector2i(32, 32)
'''+''.join(f'{x}:{y}/0 = 0\n' for y in range(6) for x in range(16))+'''
[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("Atlas")
'''


def scene():
    s='''[gd_scene format=3]

[ext_resource type="Texture2D" path="res://assets/art/backgrounds/jingdezhen/shelter_foothills.png" id="Foothills"]
[ext_resource type="Texture2D" path="res://assets/art/props/jingdezhen/shelter_exterior_props.png" id="Props"]
[ext_resource type="Texture2D" path="res://assets/art/vehicles/electric_moped.png" id="Moped"]
[ext_resource type="TileSet" path="res://assets/tilesets/jingdezhen_wet_road.tres" id="WetRoad"]
[ext_resource type="Script" path="res://scripts/chapter_06_jingdezhen/rain_field.gd" id="RainField"]
'''
    blocks={"UpperCut":(480,78,960,156),"WestRail":(178,206,356,13),"EastRail":(872,207,176,13),"ShelterFootprint":(499,184,163,58),"TruckFoot":(701,234,106,16),"BystanderMoped":(412,229,32,10),"ParkedMopedFootprint":(548,256,41,10)}
    for n,(_,_,sx,sy) in blocks.items():
        s+=f'\n[sub_resource type="RectangleShape2D" id="{n}"]\nsize = Vector2({sx}, {sy})\n'
    s+='''

[node name="road_jingdezhen" type="Node2D" unique_id=434276962]
texture_filter = 1
metadata/world_width = 960.0
metadata/world_height = 416.0
metadata/scroll_x = true
metadata/world_origin_x = 0
metadata/native_click_navigation = true
metadata/native_region = true
metadata/native_chunks = PackedStringArray()

[node name="Environment" type="Node2D" parent="." unique_id=899676571]

[node name="NPCs" type="Node2D" parent="." unique_id=1952080040]

[node name="Collisions" type="Node2D" parent="." unique_id=1426733284]

[node name="Objectives" type="Node2D" parent="." unique_id=2078945616]

[node name="ParkMoped" type="Marker2D" parent="Objectives"]
position = Vector2(548, 258)

[node name="MopedApproach" type="Marker2D" parent="Objectives"]
position = Vector2(522, 272)

[node name="Next" type="Marker2D" parent="Objectives" unique_id=1070979496]
position = Vector2(870, 326)

[node name="RainShelter" type="Marker2D" parent="Objectives"]
position = Vector2(489, 231)

[node name="SpawnPoints" type="Node2D" parent="." unique_id=637547596]

[node name="Arrival" type="Marker2D" parent="SpawnPoints" unique_id=127054249]
position = Vector2(60, 326)

[node name="RainShelterArrival" type="Marker2D" parent="SpawnPoints"]
position = Vector2(489, 246)

[node name="ParkDismount" type="Marker2D" parent="SpawnPoints"]
position = Vector2(529, 268)

[node name="MountedResume" type="Marker2D" parent="SpawnPoints"]
position = Vector2(549, 276)

[node name="Exits" type="Node2D" parent="." unique_id=775474015]

[node name="road_jingdezhen_departure_ceramics_district" type="Marker2D" parent="Exits"]
position = Vector2(870, 326)

[node name="RainWornHillsAndWorks" type="Sprite2D" parent="Environment"]
centered = false
texture = ExtResource("Foothills")
scale = Vector2(2, 2)
z_index = -10
'''
    def layer(name,cells,z,offset=(0,0)):
        nonlocal s
        raw=b"\0\0"+b"".join(struct.pack("<6h",x,y,0,u,v,0) for x,y,u,v in cells)
        s+=f'\n[node name="{name}" type="TileMapLayer" parent="Environment"]\nposition = Vector2{offset}\nz_index = {z}\ntile_set = ExtResource("WetRoad")\ntile_map_data = PackedByteArray("{base64.b64encode(raw).decode()}")\n'
    v=lambda x,y:(x*x+x//3+y*7)%4
    layer("RainFedVerge",[(x,y,8+v(x,y),1) for x in range(30) for y in (6,7,8,12)],-7)
    layer("StoneDrain",[(x,8,4 if x in (2,9,27) else 5+x%3,1) for x in (*range(12),*range(24,30))]+[(x,12,4 if x in (6,16,26) else 5+x%3,1) for x in range(30)],-5)
    layer("Tarmac",[(x,y,(0 if y==9 else 8 if y==11 else (12 if x%3==1 else 4))+v(x,y),0) for x in range(30) for y in (9,10,11) if not (y==9 and 12<=x<24)]+[(x,9,8+(1 if x==12 else 2 if x==23 else 0 if x%2 else 3),3) for x in range(12,24)],-5)
    layer("ConcreteAndGravelPullOff",[(x,y,(0 if y==7 else 12)+v(x,y),1) for x in range(12,24) for y in (7,8)],-5)
    layer("StepAndStoneApron",[(x,6,v(x,6),3) for x in range(13,19)],-4,(0,6))
    layer("WetPuddles",[(1,10,0,2),(4,11,6,2),(9,9,4,2),(11,11,2,2),(14,8,3,2),(16,11,2,2),(18,9,5,2),(21,11,2,2),(23,9,7,2),(26,10,4,2),(28,11,1,2),(9,8,7,2),(15,7,5,2),(20,8,0,2)],-3)
    layer("BayStops",[(13,7,0,4),(17,7,1,4),(19,7,2,4),(23,7,0,4)],-3)

    def spr(n,pos,region,z,scale=1,flip=False,texture="Props",offset=(0,0)):
        nonlocal s
        s+=f'''\n[node name="{n}" type="Sprite2D" parent="Environment"]
position = Vector2{pos}
centered = false
offset = Vector2{offset}
scale = Vector2({scale}, {scale})
flip_h = {str(flip).lower()}
z_index = {z}
texture = ExtResource("{texture}")
region_enabled = true
region_rect = Rect2{region}
region_filter_clip_enabled = true
'''

    spr("WetTreeWest",(25,95),(0,132,108,107),-6,1.0,True)
    spr("WetTreeMiddle",(214,119),(0,132,108,107),-6,.8)
    spr("WetTreeEast",(790,106),(0,132,108,107),-6,.91,True)
    spr("RailWestLeft",(-12,152),(117,133,236,73),-4,1)
    spr("RailWestEnd",(221,159),(117,133,236,73),-4,.67,True)
    spr("RailEast",(775,152),(117,133,236,73),-4,.86)
    # Squared native shadows ground the pasted sprite into the same palette. The closed
    # building foundation is in Collisions while the separate apron and bay are walkable.
    s+='''

[node name="ShelterContact" type="Polygon2D" parent="Environment"]
z_index = -2
polygon = PackedVector2Array(404, 211, 600, 211, 602, 226, 393, 225)
color = Color(0.10, 0.16, 0.17, 0.50)

[node name="TruckContact" type="Polygon2D" parent="Environment"]
z_index = -2
polygon = PackedVector2Array(640, 221, 765, 221, 784, 237, 628, 238)
color = Color(0.11, 0.17, 0.18, 0.56)
'''
    s+='''
[node name="LamplightOnWetStone" type="Polygon2D" parent="Environment"]
z_index = -2
polygon = PackedVector2Array(505, 208, 525, 207, 540, 211, 542, 218, 533, 224, 498, 221, 495, 217)
color = Color(0.76, 0.52, 0.24, 0.17)
'''
    spr("ShelterFacade",(394,97),(0,0,208,127),-1)
    spr("Truck",(635,169),(214,0,135,68),-1)
    spr("VisitorMoped",(383,165),(192,0,64,72),-1,1,False,"Moped")
    spr("ParkedPlayerMoped",(516,190),(64,0,64,72),1,1,False,"Moped")
    s+='''

[node name="RainField" type="Node2D" parent="Environment"]
z_index = 12
script = ExtResource("RainField")
world_bounds = Rect2(0, 0, 960, 416)
cover = Rect2(397, 93, 200, 136)
splash_bounds = Rect2(0, 253, 960, 150)
'''
    for n,(x,y,_,_) in blocks.items():
        s+=f'''\n[node name="{n}" type="StaticBody2D" parent="Collisions"]
position = Vector2({x}, {y})

[node name="Shape" type="CollisionShape2D" parent="Collisions/{n}"]
shape = SubResource("{n}")
{'disabled = true' if n=='ParkedMopedFootprint' else ''}
'''
    return s


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--out",type=Path,required=True)
    cli.add_argument("--replace",action="store_true")
    a=cli.parse_args()
    for key in (ROAD,ART,TILESET):
        f=a.out/key
        if f.exists() and not a.replace:
            cli.error(f"Will not replace {f} without --replace")
        f.parent.mkdir(parents=True,exist_ok=True)
    (a.out/ROAD).write_text(scene(),encoding="utf-8")
    (a.out/TILESET).write_text(tileset(),encoding="utf-8")
    terrain(a.out/ART)

if __name__=="__main__":
    main()
