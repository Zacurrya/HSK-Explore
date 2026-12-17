"""Explicit editor-time export for the continuous Yuzhong road loop."""
import sys
from pathlib import Path
from random import Random

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from build_chongqing_streets import txt
from chongqing import yuzhong_frontage as frontage, yuzhong_shops as shop, yuzhong_tiles as kit

W, H, S = 70, 31, 32


def cells(x0, y0, x1, y1):
    return {(x, y) for x in range(x0,x1) for y in range(y0,y1)}


def union(*rects):
    return set().union(*(cells(*rect) for rect in rects))


# Six linked streets, not a centred stripe on a wall-to-wall driveable plane.
# Main road carries two traffic lanes under a separated cycle track. The
# south market and Shibati feeders each have a single, quieter motor lane.
TRACK = union((17,7,64,9),(17,7,19,25),(39,7,41,25),(61,7,64,25),
              (17,23,64,25),(0,14,19,16))
MOTOR = union((19,9,61,13),(19,9,23,23),(41,9,44,23),(57,9,61,23),
              (19,21,61,23),(0,12,19,14))-TRACK
# Separate surface and marker pairs: vehicles park off the cycle line.
POCKETS = [(6,16,9,17),(33,6,36,7),(44,25,47,26),(64,22,65,25)]
BAYS = {
    "shibati": ((240,530),(240,561)),
    "jiefangbei": ((1104,210),(1104,182)),
    "halfway": ((1456,817),(1456,849)),
    "cangbai": ((2060,750),(2100,750)),
}
ROAD = TRACK | union(*POCKETS)
PAVING = union((0,10,17,12),(0,16,17,19),(15,5,17,27),(15,5,67,7),
               (64,7,67,27),(17,25,67,27),(0,25,15,27),
               (23,13,39,15),(23,19,39,21),(23,15,25,19),(37,15,39,19),
               (44,13,57,15),(44,19,57,21),(44,15,46,19),(55,15,57,19),
               (12,19,15,25))
STEPS = cells(12,19,15,25)
CROSS_H = union((11,12,13,16),(27,7,29,13),(49,7,51,13),(28,21,30,25),(50,21,52,25))
CROSS_V = union((17,16,23,18),(39,16,44,18),(57,16,64,18))
CROSS = CROSS_H | CROSS_V
WALK = (PAVING - ROAD - MOTOR) | CROSS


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


def terrain():
    rng=Random(29)
    def texture(group,kind):
        return {at:kind+str(rng.randrange(4)) for at in sorted(group)}
    stone=cells(0,5,W,H)-ROAD-MOTOR-WALK
    planter=union((0,9,14,10),(65,4,70,5),(67,13,70,20),(0,27,70,29)) & stone
    result=kit.layer("SandstoneAndTerraces",texture(stone-planter,'rock'))
    result+=kit.layer("TerraceGardens",texture(planter,'garden'))
    result+=kit.layer("StonePaving",texture(WALK-CROSS-STEPS,'paving'))
    result+=kit.layer("UpperAndMarketAsphalt",texture(MOTOR,'asphalt'))
    result+=kit.layer("ProtectedTwoWayTrack",texture(ROAD,'track'))
    result+=kit.layer("MarketStairs",{p:'steps' for p in STEPS})
    result+=kit.layer("StairParapets",{(x,y):'handrail_'+s for y in range(19,25)
                                      for x,s in [(11,'left'),(15,'right')]})
    tactile={(x,y):'tactile_end' if x in (11,12,27,28,49,50,51,29) else 'tactile'
             for y in (5,10,13,18,19,26) for x in range(W) if (x,y) in WALK-CROSS and x not in (15,16,64,65,66)}
    result+=kit.layer("TactileWay",{k:v for k,v in tactile.items() if k[1]!=18 or k[0]<=14})
    edge={d:{} for d in "NESW"}
    turns={}
    for x,y in sorted(MOTOR|ROAD):
        if (x,y) in CROSS:continue
        direction=[]
        for a,b,d in ((0,-1,'N'),(1,0,'E'),(0,1,'S'),(-1,0,'W')):
            adj=x+a,y+b
            if adj in WALK-CROSS or (adj in stone and adj not in ROAD):
                edge[d][x,y]=('grate_' if (x+2*y)%9==3 else 'kerb_')+d
                direction.append(d)
            elif (x,y) in MOTOR and adj in TRACK:
                edge[d][x,y]='separator_'+d
            elif (x,y) in TRACK and adj in MOTOR:
                edge[d][x,y]='stud_'+d
            elif (x,y) in union(*POCKETS) and adj not in TRACK:
                edge[d][x,y]='bay_'+d
        for a,b,d in [('W','N','N'),('N','E','E'),('E','S','S'),('S','W','W')]:
            if a in direction and b in direction:
                turns[x,y]=('cycle' if (x,y) in ROAD else 'street')+'_out_'+d
    for d,band in edge.items():
        result+=kit.layer("KerbsAndBuffers"+d,band)
    for x,y,d in [(17,14,'N'),(17,15,'W'),(39,8,'W'),(40,8,'S'),
                  (39,23,'N'),(40,23,'E'),(18,8,'S'),(18,23,'E'),
                  (61,8,'W'),(61,23,'N')]:
        if (x,y) in TRACK: turns[x,y]='cycle_in_'+d
    result+=kit.layer("SweptCornerStones",turns)
    # T-bars for motorists at the two breaks in the median. These stay off
    # the cycle surface and off the pedestrian crossing stripes.
    result+=kit.layer("KeepCycleCrossingsClear",{
        (x,y):mark for x,mark,rows in [(38,"stop_E",(11,12,21,22)),(41,"stop_W",(9,10)),
            (26,"stop_E",(11,12)),(29,"stop_W",(9,10)),(48,"stop_E",(11,12)),
            (51,"stop_W",(9,10)),(30,"stop_W",(21,22)),(52,"stop_W",(21,22))]
        for y in rows})
    result+=kit.layer("FootCrossings",{**{p:'zebra_N' for p in CROSS_H},**{p:'zebra_E' for p in CROSS_V}})
    # Road centre and approach arrows, intentionally interrupted at junctions.
    result+=kit.layer("YellowDivision",{(x,11):'double_N' for x in [*range(23,39),*range(44,57)] if (x,11) not in CROSS})
    result+=kit.layer("UphillDivision",{(x,y):'double_W' for x in (21,59) for y in range(13,21) if (x,y) not in CROSS})
    paint={}
    for y,lo,hi in [(8,19,61),(15,0,17),(24,19,61)]:
        for x in range(lo,hi):
            if x in (39,40) or (x,y) in CROSS:continue
            paint[x,y]='broken_N'
            if x in (3,10,22,31,37,44,54,59) and (x,y-1) in TRACK:
                paint[x,y-1]='symbol_N'
    for x in (18,40,62):
        for y in range(9,23):
            if (x,y) in CROSS or (x==18 and y in (14,15)):continue
            paint[x,y]='broken_W'
            if y in (11,19):paint[x-1,y]='symbol_N'
    for x,y,d in [(2,13,'E'),(8,13,'E'),(24,10,'W'),(34,10,'W'),(46,10,'W'),(53,10,'W'),
                  (26,11,'E'),(37,11,'E'),(48,11,'E'),(55,11,'E'),(24,22,'W'),(36,22,'W'),
                  (45,22,'W'),(55,22,'W'),(21,14,'N'),(42,14,'S'),(59,19,'N')]:
        paint[x,y]='arrow_'+d
    for x,y in [(8,11),(31,10),(38,20),(53,11),(48,22),(65,19),(12,26)]:
        paint[x,y]='utility_cover'
    result+=kit.layer("BicycleStencilsAndMotorMarkings",paint)
    result+=kit.layer("LowerEdgeDrain",{(x,27):'terrace_cap' for x in range(70)})
    result+=kit.layer("RiversideRail",{(x,27):'fence' for x in range(70)})
    return result


# (post centre, base, width, depth) in native pixels; shadows never block.
# Feet have 5px clearance in street_walk. A* sees the same edges as keyboard.
SIGNS = [(303,559),(1036,202),(1524,842),(2114,682)]
SIGNALS = [(344,382),(810,219),(1660,218),(1555,474),(760,583),(866,854)]
TROUGHS = [(60,608),(188,606),(330,608),(1292,860),(1640,862),(1892,862),(1990,862)]
BASES = [(x,y,10,7) for x,y in [*SIGNS,*SIGNALS,(85,567)]] + [
    (x,y,90,11) for x,y in TROUGHS] + [
    (188,562,16,7),(957,190,16,7),(1389,839,16,7),(154,355,16,7),
    (657,181,16,7),(778,189,16,7),(1001,171,16,7),(2090,814,16,7)]


def city():
    out=''
    count=0
    def piece(key,x,y,flip=False):
        nonlocal count,out
        count+=1
        out+=shop.sprite(key+str(count),key,x,y,flip)
    def shopfront(key,x,y,short=False):
        nonlocal out
        piece(key+'_base' if short else key,x,y)
        out+=txt('ShopFascia'+str(count),shop.TEXT[key],x,y-112,80,15,0)
    def station(key,x,y,word):
        nonlocal out
        piece(key,x,y)
        out+=txt('Portal'+str(count),word,x,y-104,121,14,0)

    # A residential ledge above the repair yard, two quieter mixed-use
    # blocks below the arterial and the crown behind the pedestrian square.
    for x,key in [(64,'Tea'),(256,'Bakery')]:
        piece('Apartment',x,128)
        piece(key+'_roof',x,32)
        shopfront(key,x,320)
    piece('Office',448,96)
    piece('Apartment',448,192)
    piece('RepairDoor',416,320)
    out+=txt('ServiceSign','修车',416,211,70,14,0)
    # Apartment and office floors can project above the north movement
    # limit; skyline buildings remain visible over the lower station roofs.
    for x in [576,768,960,1344,1728,1920]:
        piece('Apartment' if x in (576,960,1728) else 'Office',x,-32)
    for x,k in [(576,'Chemist'),(768,'Books'),(960,'Flower'),(1344,'Tea'),(1728,'Noodle'),(1920,'Bakery')]:
        shopfront(k,x,160)
    station('Passage',1152,160,'解放碑  ↑')
    station('Metro',1536,160,'2  临江门')
    piece('NightTree',2080,160)
    # The lower laneway is tucked under the raised upper road.
    for x,key in [(896,'Noodle'),(1088,'Tea'),(1568,'Books')]:
        shopfront(key,x,608,True)
    piece('EastEntry',1712,608)
    piece('Terrace',96,800)
    shopfront('Flower',288,800)
    piece('PlaneTree',88,800)
    piece('NightTree',333,319)
    piece('PlaneTree',511,160)
    piece('NightTree',1980,159)
    for x in (300,698,1427,1780):
        piece('Lamp',x,319 if x==300 else 162)
    for x,y in SIGNALS:
        if (x//32,y//32) not in TRACK|MOTOR:
            piece('Signal',x,y)
    for x,y in TROUGHS:
        piece('Planter',x,y)
    for x,y in [(190,438),(1032,350),(1710,412),(1120,735),(1516,735)]:
        piece('Commuter' if x in (190,1510) else 'Cab',x,y, y in (350,735))
    piece('Northbound',702,499)
    piece('Southbound',1356,490)
    piece('Northbound',1920,501)
    for x in range(96,2350,192):
        piece('Eave',x,992)
    for i in range(7):
        piece(('FlowerWall','BrickEnd','BrickEnd')[i%3],2192,96*(i+1))
    piece('EastStair',2192,800)
    out+=txt('EastWay','洪崖洞',2192,693,83,14,0)
    piece('NightTree',2204,520)
    piece('BrickEnd',2192,896)
    # Street furniture belongs outside active crossings and the parking surface.
    for k,(x,y) in enumerate(SIGNS):
        piece('Parking',x,y)
        out+=txt('ParkingText'+str(k),'P',x,y-81,26,17,0)
    piece('Sign',85,567)
    out+=txt('Direction','← 十八梯 · 火锅',85,485,118,14,0)
    return out


def marker(name, group, at):
    return f'[node name="{name}" type="Marker2D" parent="{group}"]\nposition = Vector2{at}\n\n'


def author():
    scenes=ROOT/"scenes/chapter_09_chongqing"
    out=f'''[gd_scene format=3]

{kit.REF}
{shop.REF}
[ext_resource type="PackedScene" path="res://scenes/chapter_09_chongqing/parts/hongyadong_upper_skyline.tscn" id="East"]
[ext_resource type="PackedScene" path="res://scenes/chapter_09_chongqing/parts/jiaochangkou_upper_skyline.tscn" id="West"]
[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="CqFont"]
{frontage.cast_refs("yuzhong_roads")}

'''
    groups={"Walkable":rects(WALK),"Rideable":rects(ROAD)}
    for i,(x,y,w,h) in enumerate(BASES):
        out+=f'[sub_resource type="RectangleShape2D" id="Base{i}"]\nsize = Vector2({w}, {h})\n\n'
    for group, items in groups.items():
        for i,(x,y,x1,y1) in enumerate(items):
            out+=f'[sub_resource type="RectangleShape2D" id="{group}{i}"]\nsize = Vector2({(x1-x)*S}, {(y1-y)*S})\n\n'
    out+=f'''[node name="CqYuzhongRoads" type="Node2D"]
texture_filter = 1
metadata/world_width = {W*S}
metadata/world_height = {H*S}
metadata/native_click_navigation = true

[node name="Environment" type="Node2D" parent="."]

[node name="MountainLight" type="Polygon2D" parent="Environment"]
polygon = PackedVector2Array(0,-128,2240,-128,2240,992,0,992)
color = Color(0.54,0.61,0.67,1)

[node name="SkylineWest" parent="Environment" instance=ExtResource("West")]
position = Vector2(0,-116)

[node name="SkylineEast" parent="Environment" instance=ExtResource("East")]
position = Vector2(1220, -100)

'''
    out+=terrain()+city()
    frontage.RESIDENTS["yuzhong_roads"]=[
        ('Mechanic',188,562,11,0,'road_help','white'),
        ('CrossingLocal',957,190,14,1,'road_corners','white'),
        ('TeaStall',1389,839,22,0,'road_tea','blue'),
        ('Baker',154,355,9,0),('Buyer',351,580,15,1),
        ('WatchRepair',657,181,3,0),('BellShop',778,189,10,0),
        ('Shopping',1001,171,6,3),('ShopFriend',1365,181,7,0),('Delivery',1731,186,20,0),
        ('CangbaiGuest',2122,571,21,0),('RiversideCouple',2090,814,19,0),('Tourist',1840,823,25,0),
    ]
    out+='[node name="NPCs" type="Node2D" parent="."]\n\n'+frontage.people("yuzhong_roads")
    out+='[node name="Promenades" type="Node2D" parent="."]\n\n'
    for name,pos in {"Buyer":(455,580),"Delivery":(1800,186),"ShopFriend":(1280,181),
                     "Tourist":(1625,823),"CangbaiGuest":(2122,456)}.items():
        out+=marker(name,"Promenades",pos)
    for key,rows in {
        "SpawnPoints":{"from_food_lane":(106,562),"from_clock":(1162,192),"from_hongyadong":(2080,797),
                       "from_jiaochangkou":(1536,195)},
        "Exits":{"to_food_lane":(122,564),"to_clock":(1152,168),"to_hongyadong":(2122,764),
                 "to_jiaochangkou":(1536,168)},
        "EncounterAnchors":{"road_help":(165,565),"road_corners":(933,192),"road_tea":(1362,838)},
        "Parking":{k:v[0] for k,v in BAYS.items()},
        "ParkingAccess":{k:v[1] for k,v in BAYS.items()},
    }.items():
        out+=f'[node name="{key}" type="Node2D" parent="."]\n\n'
        for a,b in rows.items():out+=marker(a,key,b)
    out+='[node name="Collisions" type="Node2D" parent="."]\n\n'
    for i,(x,y,w,h) in enumerate(BASES):
        out+=f'[node name="Base{i}" type="StaticBody2D" parent="Collisions"]\nposition = Vector2({x}, {y-h/2})\n\n[node name="Shape" type="CollisionShape2D" parent="Collisions/Base{i}"]\nshape = SubResource("Base{i}")\n\n'
    for group,items in groups.items():
        out+=f'[node name="{group}" type="Node2D" parent="."]\n\n'
        for i,(x,y,x1,y1) in enumerate(items):
            out+=f'[node name="Block{i}" type="StaticBody2D" parent="{group}"]\nposition = Vector2({(x+x1)*S/2}, {(y+y1)*S/2})\ncollision_layer = 0\ncollision_mask = 0\n\n[node name="Shape" type="CollisionShape2D" parent="{group}/Block{i}"]\nshape = SubResource("{group}{i}")\n\n'
    (scenes/"cq_yuzhong_roads.tscn").write_text(out.rstrip()+"\n")


if __name__=="__main__":
    kit.export()
    shop.export()
    author()
