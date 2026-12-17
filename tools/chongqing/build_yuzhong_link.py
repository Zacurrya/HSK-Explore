"""Explicit editor export for the continuous Yuzhong road loop (32 px grid)."""
import base64
import struct
import sys
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from build_chongqing_streets import txt
from chongqing import yuzhong_frontage as frontage

W, H = 70, 31
S = 32


def cells(x0, y0, x1, y1):
    return {(x, y) for x in range(x0, x1) for y in range(y0, y1)}


ROAD = set().union(cells(3, 14, 19, 17), cells(17, 7, 20, 25),
                   cells(17, 7, 64, 10), cells(61, 7, 64, 25),
                   cells(17, 22, 64, 25), cells(39, 7, 42, 25))
WALK = {(x+a,y+b) for x,y in ROAD for a,b in [(-1,0),(1,0),(0,-1),(0,1),
                                             (-1,-1),(1,1),(-1,1),(1,-1)]} - ROAD
CROSS_H = set().union(cells(9,14,10,17),cells(29,7,30,10),cells(55,7,56,10),
                      cells(26,22,27,25),cells(49,22,50,25))
CROSS_V = set().union(cells(17,18,20,19),cells(39,13,42,14), cells(61,16,64,17))
WALK |= CROSS_H | CROSS_V
BAYS = {
    "shibati": ((240,528),(240,556)),
    "jiefangbei": ((1104,238),(1104,210)),
    "halfway": ((1456,780),(1456,814)),
    "cangbai": ((2031,750),(2060,750)),
}


def rects(group):
    active = {}
    out = []
    for y in range(H):
        used = set()
        xs = sorted(x for x, yy in group if yy==y)
        runs = []
        for x in xs:
            if runs and runs[-1][-1]==x: runs[-1]=(runs[-1][0],x+1)
            else: runs.append((x,x+1))
        for a,b in runs:
            if (a,b) in active:
                idx=active[a,b]
                out[idx]=(a,out[idx][1],b,y+1)
            else:
                idx=len(out)
                active[a,b]=idx
                out.append((a,y,b,y+1))
            used.add((a,b))
        active={k:v for k,v in active.items() if k in used}
    return out


def tile_layer(label, group, row):
    raw=b"\x00\x00"+b"".join(struct.pack("<6h",x,y,0,(x*17+y*17+x*y)%4,row,0) for x,y in sorted(group))
    return f'''[node name="{label}" type="TileMapLayer" parent="Environment"]
texture_filter = 1
tile_set = ExtResource("StreetTiles")
tile_map_data = PackedByteArray("{base64.b64encode(raw).decode()}")

'''


def paint_sheet():
    # Original pixel façades: native 144x112 cels with deep service bays
    # below half-timber/ordinary recent shop-houses, not wallpaper.
    w,h=144,112
    sheet=Image.new("RGBA",(w*6,h))
    for j,(stucco,shadow,frame,canvas) in enumerate([
        ("#a69983","#4f514e","#4e4b48","#8e564a"),
        ("#9a7865","#51484b","#3e4147","#96816a"),
        ("#9ca39a","#4f5863","#424d60","#5f797d"),
        ("#899888","#374d56","#343f4e","#465f63"),
        ("#787484","#404657","#303845","#9e7254"),
        ("#817c7b","#323f50","#333745","#4d6160"),
    ]):
        im=Image.new("RGBA",(w,h)); d=ImageDraw.Draw(im); rng=Random(12+j*26)
        d.ellipse((0,97,w-1,111),fill=(23,30,44,95))
        d.rectangle((8,13,135,102),fill=stucco,outline="#292e37",width=2)
        d.rectangle((112,14,135,101),fill=shadow)
        d.rectangle((8,86,135,102),fill=shadow)
        for y in range(29,84,11):
            d.line((9,y,112,y),fill=shadow,width=1)
            for _ in range(12):
                x=rng.randint(10,106); d.line((x,y+2,x+rng.randint(0,3),y+2),fill=shadow)
        for x in (16,49,82):
            for y in (29,55):
                d.rectangle((x,y,x+21,y+19),fill=frame,outline=shadow,width=2)
                d.rectangle((x+3,y+3,x+18,y+16),fill="#707d82" if j<3 else "#efbb79")
                if j%2: d.rectangle((x+4,y+3,x+17,y+6),fill="#a7a490")
                d.line((x+9,y+2,x+9,y+16),fill=frame,width=2)
                d.line((x+3,y+13,x+18,y+13),fill=frame)
                d.line((x,y+20,x+21,y+20),fill=shadow,width=2)
        d.polygon([(3,23),(12,10),(24,4),(131,4),(141,17),(138,25),(111,22),(16,24)],fill=frame,outline="#252a37",width=2)
        for x in range(15,133,5): d.line((x,8,x-2,18),fill=shadow,width=2)
        d.line((9,21,136,21),fill="#aea99b")
        for i in range(2):
            x=19+51*i
            d.rectangle((x+4,77,x+36,100),fill=frame,outline="#2e3235")
            d.rectangle((x+8,82,x+32,97),fill="#927253" if j<3 else "#e7a772")
            d.rectangle((x+9,85,x+32,91),fill="#e2bf7b")
            d.line((x+18,82,x+18,100),fill=shadow,width=2)
            d.polygon([(x-2,77),(x+4,70),(x+40,70),(x+42,78)],fill=canvas,outline=shadow)
            for x0 in range(x+5,x+40,5): d.line((x0,72,x0-1,77),fill="#afa186",width=1)
        d.rectangle((118,76,131,101),fill=frame)
        d.line((118,76,118,101),fill="#bba384")
        sheet.paste(im,(j*w,0))
    sheet.save(ROOT/"assets/art/props/chongqing_streets/road_fronts.png",optimize=True)


def atlas_sprite(name, at, cell, tex="Props", width=96, height=96):
    x,y=at
    return f'''[node name="{name}" type="Sprite2D" parent="Environment"]
texture = ExtResource("{tex}")
position = Vector2({x}, {y-height/2})
region_enabled = true
region_rect = Rect2({cell%6*width}, {cell//6*height}, {width}, {height})

'''


def marker(name, group, at):
    return f'[node name="{name}" type="Marker2D" parent="{group}"]\nposition = Vector2{at}\n\n'


def polygon(name, points, color):
    coords = ", ".join(str(c) for p in points for c in p)
    return f'[node name="{name}" type="Polygon2D" parent="Environment"]\npolygon = PackedVector2Array({coords})\ncolor = Color{color}\n\n'


def stripe(name,x,y,x1,y1,color):
    return polygon(name, ((x,y),(x1,y),(x1,y1),(x,y1)),color)


def author():
    scenes=ROOT/"scenes/chapter_09_chongqing"
    out='''[gd_scene format=3]

[ext_resource type="TileSet" path="res://assets/tilesets/chongqing_streets.tres" id="StreetTiles"]
[ext_resource type="Texture2D" path="res://assets/art/props/chongqing_streets/yuzhong.png" id="Props"]
[ext_resource type="Texture2D" path="res://assets/art/props/chongqing_streets/road_fronts.png" id="Fronts"]
[ext_resource type="PackedScene" path="res://scenes/chapter_09_chongqing/parts/hongyadong_upper_skyline.tscn" id="East"]
[ext_resource type="PackedScene" path="res://scenes/chapter_09_chongqing/parts/jiaochangkou_upper_skyline.tscn" id="West"]
[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="CqFont"]
'''
    out+=frontage.CAST+"\n"
    out+='''[sub_resource type="StyleBoxFlat" id="Plaque"]
bg_color = Color(0.12, 0.23, 0.23, 1)
border_width_bottom = 1
border_color = Color(0.58, 0.63, 0.61, 1)

'''
    groups={"Walkable":rects(WALK),"Rideable":rects(ROAD)}
    for group, items in groups.items():
        for i,(x,y,x1,y1) in enumerate(items):
            out+=f'[sub_resource type="RectangleShape2D" id="{group}{i}"]\nsize = Vector2({(x1-x)*S}, {(y1-y)*S})\n\n'
    out+=f'''[node name="CqYuzhongRoads" type="Node2D"]
texture_filter = 1
metadata/world_width = {W*S}
metadata/world_height = {H*S}
metadata/native_click_navigation = true

[node name="Environment" type="Node2D" parent="."]

'''
    out+=stripe("MountainLight",0,0,W*S,H*S,(.48,.49,.55,1))
    out+='''[node name="SkylineWest" parent="Environment" instance=ExtResource("West")]
position = Vector2(0, 0)

[node name="SkylineEast" parent="Environment" instance=ExtResource("East")]
position = Vector2(1220, 12)

'''
    out+=tile_layer("TerracedStone",cells(0,6,W,H) - WALK - ROAD,7)
    out+=tile_layer("RaisedPavedCourtyards",(cells(1,9,16,13)|cells(22,12,36,20)|
                                            cells(44,12,60,21)|cells(3,19,16,26)) - WALK - ROAD,4)
    out+=tile_layer("SidewalkAndCrossings",WALK,0)
    out+=tile_layer("ScooterAndLocalTraffic",ROAD,5)
    out+=stripe("RidgeRetainingStone",480,164,2083,196,(.38,.41,.43,1))
    out+=stripe("RidgeStoneCoping",480,180,2083,184,(.67,.65,.59,1))
    out+=stripe("RidgeStoneBase",480,191,2083,196,(.25,.32,.35,1))
    out+=stripe("UpperSunlight",530,188,2091,194,(.65,.60,.54,1))
    # Painted centre dashes, repeated only along genuine lanes. Brighter zebrastreifen override.
    # All stripes below are authored 2D nodes, not a runtime mesh.
    stripe_index=0
    for y,a,b in [(15,4,17),(8,20,61),(23,20,61)]:
        for x in range(a,b):
            if (x,y) in CROSS_H or x in (39,40,41):continue
            out+=stripe("Dashed"+str(stripe_index),x*S+7,y*S+15,x*S+25,y*S+18,(.70,.67,.61,1)); stripe_index+=1
    for x,a,b in [(18,10,14),(18,17,22),(40,10,22),(62,10,22)]:
        for y in range(a,b):
            if (x,y) in CROSS_V:continue
            out+=stripe("Dashed"+str(stripe_index),x*S+15,y*S+7,x*S+18,y*S+25,(.70,.67,.61,1)); stripe_index+=1
    for i,(x,y) in enumerate(sorted(CROSS_H|CROSS_V)):
        for j in range(4):
            if (x,y) in CROSS_H:
                out+=stripe(f"Cross{i}_{j}",x*S+4,y*S+j*8+1,x*S+28,y*S+j*8+4,(.77,.75,.67,1))
            else:
                out+=stripe(f"Cross{i}_{j}",x*S+j*8+1,y*S+4,x*S+j*8+4,y*S+28,(.77,.75,.67,1))
    for i,(slug,(bike,foot)) in enumerate(BAYS.items()):
        x,y=bike
        out+=stripe(f"Bay{i}",x-22,y-13,x+22,y+14,(.29,.39,.38,1))
        for k,delta in enumerate((-23,22)):
            out+=stripe(f"BayBorder{i}_{k}",x+delta,y-15,x+delta+2,y+14,(.85,.71,.44,1))
        sx,sy=foot[0]+(28 if slug=="shibati" else -33),foot[1]-19
        out+=stripe(f"ParkingPost{i}",sx-2,sy-12,sx+2,sy+18,(.23,.29,.30,1))
        out+=txt(f"BaySign{i}","P",sx,sy-27,20,14,1)
    props=[
        (112,421,0),(257,417,1),(420,415,0),(462,593,1),(596,621,0),(743,400,2),
        (745,597,1),(899,602,0),(1054,621,1),(1188,611,2),(1408,606,2),(1548,607,3),
        (1644,430,3),(1791,444,4),(1930,475,5),(1914,570,4),(1817,620,5),(1660,652,3),
        (630,174,2),(786,178,2),(934,180,1),(1093,183,3),(1248,180,2),(1400,183,3),
        (1567,178,3),(1734,183,4),(1885,177,5),(2042,176,4),
        (97,711,1),(264,702,0),(422,714,1),(221,841,0),(394,827,1),
        (741,373,0),(915,371,1),(1086,370,2),(1498,374,4),(1667,362,5),(1820,350,3),
        (689,931,0),(884,932,1),(1080,920,3),(1268,936,3),(1487,937,4),(1708,936,5),(1939,940,5),
    ]
    # Terrace tops and cornices physically break up the city blocks. They
    # never overlap an authored travel surface.
    for i,(x,y,x1) in enumerate([(34,655,509),(680,382,1215),(1420,381,1898),(74,827,509),(672,898,1944)]):
        out+=stripe(f"TerraceShade{i}",x,y+6,x1,y+26,(.28,.34,.37,1))
        out+=stripe(f"TerraceTop{i}",x,y,x1,y+7,(.61,.60,.55,1))
        for j,xs in enumerate(range(x+12,x1-2,30)):
            out+=stripe(f"StoneJoin{i}_{j}",xs,y+8,xs+2,y+21,(.38,.41,.41,1))
    for i,(x,y,c) in enumerate(props):
        # Upper shops are planted on the top kerb, not floating ahead of
        # the distant skyline art. Align their bottom edge to the coping.
        out+=atlas_sprite(f"Facade{i}",(x,y+16 if y<195 else y),c,"Fronts",144,112)
    for i,(x,y,c) in enumerate([
        (79,418,0),(343,418,1),(475,576,4),(451,417,11),(120,600,0),(296,591,17),(366,589,4),(127,741,0),(447,742,1),(105,865,0),
        (82,652,4),(216,649,4),(405,648,4),(276,701,6),
        (852,381,5),(930,381,5),(1008,381,5),(1494,390,5),(1567,390,5),(1634,388,5),
        (1120,520,2),(849,541,0),(740,494,4),(844,482,4),(1005,473,11),
        (1413,500,9),(1517,492,5),(1835,517,3),(1629,510,7),
        (626,395,6),(630,511,1),(757,674,10),(809,673,4),(1123,408,11),(1178,419,6),
        (1101,166,6),(1280,191,4),(1005,185,2),(1500,180,2),(1533,409,6),(1790,177,2),
        (1844,405,9),(1950,412,7),(1635,650,3),(1488,650,7),(1186,660,0),(1619,868,7),
        (1819,870,9),(1910,875,3),(2070,861,3),(2144,725,9),(2130,589,3),(2165,700,7)
    ]):out+=atlas_sprite(f"LocalDetail{i}",(x,y),c)
    for i,(copy,x,y,w) in enumerate([
        ("← 十八梯 · 火锅",110,510,124),("解放碑 ↑",1204,160,88),("← 民权路",886,575,77),
        ("沧白路 →",1909,707,80),("洪崖洞 →",2084,753,83),
    ]):
        out+=stripe(f"WayfindingPost{i}",x-2,y+19,x+2,y+40,(.28,.32,.34,1))
        out+=txt(f"RoadSign{i}",copy,x,y,w,14,1)
    frontage.RESIDENTS["yuzhong_roads"]=[
        ('Mechanic',195,558,11,0,'road_help','white'),
        ('CrossingLocal',959,205,14,1,'road_corners','white'),
        ('TeaStall',1430,808,22,0,'road_tea','blue'),
        ('Baker',104,563,9,0),('Buyer',356,551,15,1),
        ('WatchRepair',655,187,3,0),('BellShop',778,207,10,0),
        ('Shopping',1059,201,6,3),('ShopFriend',1365,206,7,0),('Delivery',1634,205,20,0),
        ('CangbaiGuest',2068,740,21,0),('RiversideCouple',2090,797,19,0),('Tourist',1914,810,25,0),
    ]
    out+='[node name="NPCs" type="Node2D" parent="."]\n\n'+frontage.people("yuzhong_roads")
    out+='[node name="Promenades" type="Node2D" parent="."]\n\n'
    for name,pos in {"Buyer":(455,551),"Delivery":(1800,207),"ShopFriend":(1266,208),
                     "Tourist":(1755,810),"CangbaiGuest":(2068,686)}.items():
        out+=marker(name,"Promenades",pos)
    for key,rows in {
        "SpawnPoints":{"from_food_lane":(122,552),"from_clock":(1167,205),"from_hongyadong":(2064,799)},
        "Exits":{"to_food_lane":(144,550),"to_clock":(1204,205),"to_hongyadong":(2075,771)},
        "EncounterAnchors":{"road_help":(192,549),"road_corners":(960,207),"road_tea":(1410,815)},
        "Parking":{k:v[0] for k,v in BAYS.items()},
        "ParkingAccess":{k:v[1] for k,v in BAYS.items()},
    }.items():
        out+=f'[node name="{key}" type="Node2D" parent="."]\n\n'
        for a,b in rows.items():out+=marker(a,key,b)
    for group,items in groups.items():
        out+=f'[node name="{group}" type="Node2D" parent="."]\n\n'
        for i,(x,y,x1,y1) in enumerate(items):
            out+=f'[node name="Block{i}" type="StaticBody2D" parent="{group}"]\nposition = Vector2({(x+x1)*S/2}, {(y+y1)*S/2})\ncollision_layer = 0\ncollision_mask = 0\n\n[node name="Shape" type="CollisionShape2D" parent="{group}/Block{i}"]\nshape = SubResource("{group}{i}")\n\n'
    (scenes/"cq_yuzhong_roads.tscn").write_text(out.rstrip()+"\n")


if __name__=="__main__":
    paint_sheet()
    author()
