"""Explicit editor-time export for the continuous Yuzhong road loop."""
import argparse
import sys
from pathlib import Path
from random import Random

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from build_chongqing_streets import txt
from recipes import chongqing_native_blocks as native
from chongqing import yuzhong_frontage as frontage, yuzhong_shops as shop, yuzhong_tiles as kit

W, H, S = 80, 31, 32


def cells(x0, y0, x1, y1):
    return {(x, y) for x in range(x0,x1) for y in range(y0,y1)}


def union(*rects):
    return set().union(*(cells(*rect) for rect in rects))


# Six linked streets, not a centred stripe on a wall-to-wall driveable plane.
# Main road carries two traffic lanes under a separated cycle track. The
# southern market has two smaller lanes; the Shibati feeder is one-way.
TRACK = union((17,7,64,9),(17,7,19,25),(39,7,41,25),(61,7,64,25),
              (17,23,64,25),(0,14,19,16))
MOTOR = union((19,9,61,13),(19,9,23,23),(41,9,44,23),(57,9,61,23),
              (19,20,61,23),(0,12,19,14))-TRACK
# Streets and the cycleway have independent topology. These are the only
# three places where motor vehicles pass THROUGH the two-way cycleway.
# Walk and ride surfaces remain separate except at pedestrian zebras.
CONFLICTS = union((17,12,19,14),(39,9,41,13),(39,20,41,23))
CARRIAGEWAY = MOTOR | CONFLICTS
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
               (12,19,15,25), (66,21,80,23), (66,25,80,27), (77,22,80,26))
STEPS = cells(12,19,15,25)
CROSS_H = union((11,12,13,16),(27,7,29,13),(49,7,51,13),(28,20,30,25),(50,20,52,25))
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
    result+=kit.layer("TerraceGardens",texture(planter|cells(70,23,77,25),'garden'))
    result+=native.layer("StonePaving",{p:((0,1,3,2,0,1,3)[(p[0]*5+p[1]*7)%7],1) for p in WALK-CROSS-STEPS})
    result+=kit.layer("UpperAndMarketAsphalt",texture(MOTOR,'asphalt'))
    result+=kit.layer("ProtectedTwoWayTrack",texture(TRACK-CONFLICTS,'track'))
    result+=kit.layer("FlushCycleCrossings",texture(CONFLICTS,'conflict'))
    result+=kit.layer("ParkingAprons",texture(union(*POCKETS),'apron'))
    result+=kit.layer("MarketStairs",{p:'steps' for p in STEPS})
    result+=kit.layer("StairParapets",{(x,y):'handrail_'+s for y in range(19,25)
                                      for x,s in [(11,'left'),(15,'right')]})
    # A dotted warning strip belongs at the end of a crossing, not
    # everywhere a sidewalk happens to share the crossing's x coordinate.
    tactile={}
    for y,lo,hi in ((5,17,64),(10,0,17),(18,0,15),(26,0,65)):
        for x in range(lo,hi):
            if (x,y) in PAVING-ROAD-MOTOR-CROSS:
                tactile[x,y]='tactile'
    edges={d:{} for d in "NESW"}
    corners={}
    for x,y in sorted(ROAD|MOTOR):
        at=x,y
        outer=[]
        for dx,dy,d in ((0,-1,'N'),(1,0,'E'),(0,1,'S'),(-1,0,'W')):
            adj=x+dx,y+dy
            if at in CROSS:
                if adj in (PAVING-ROAD-MOTOR):
                    # Tactile tile at the kerb ramp faces the actual zebra.
                    tactile[adj]='warning_'+dict(N='S',S='N',W='E',E='W')[d]
                continue
            if adj in (WALK-CROSS) or adj in stone:
                if at in union(*POCKETS): edges[d][at]='apron_edge_'+d
                else: edges[d][at]=('grate_' if (x+2*y)%11==3 else 'kerb_')+d
                outer.append(d)
            elif at in MOTOR and adj in TRACK and adj not in CONFLICTS:
                edges[d][at]='separator_'+d
            elif at in TRACK-CONFLICTS and adj in MOTOR:
                edges[d][at]='stud_'+d
            elif at in CONFLICTS and adj in CARRIAGEWAY-CONFLICTS:
                edges[d][at]='cross_edge_'+d
        for a,b,d in [('W','N','N'),('N','E','E'),('E','S','S'),('S','W','W')]:
            if a in outer and b in outer and at not in union(*POCKETS):
                corners[at]=('cycle' if at in TRACK else 'street')+'_radius_'+d
    result+=kit.layer("TactileWay",tactile)
    for d,band in edges.items():
        result+=kit.layer("KerbsAndBuffers"+d,band)
    result+=kit.layer("SweptCornerStones",corners)
    # Each set of give-way teeth faces approaching motor traffic and stops
    # short of the cycle crossing. There are NO barriers across the road.
    stops={}
    for x,ys,d in [(16,(12,13),'E'),(38,(11,12),'E'),(41,(9,10),'W')]:
        for y in ys: stops[x,y]='teeth_'+d
    for x,y,d in [(38,22,'E'),(41,20,'W')]: stops[x,y]='teeth_'+d
    result+=kit.layer("YieldToCycleCrossing",stops)
    result+=kit.layer("FootCrossings",{p:('cycle_zebra_' if p in TRACK else 'zebra_')+
        ('N' if p in CROSS_H else 'E') for p in CROSS})
    # Left lane is never marked for rightward traffic. At 3-way junctions
    # and corner radii keep the driving surface clear of longitudinal paint.
    lane={}
    for x in [*range(23,39),*range(44,57)]:
        if (x,11) not in CROSS: lane[x,11]='arterial_N'
        if (x,21) not in CROSS: lane[x,21]='market_mid_N'
    for x in (21,59):
        for y in range(13,20):
            if (x,y) not in CROSS and not (x==21 and y==13):
                lane[x,y]='arterial_W'
    result+=kit.layer("RoadCentreLines",lane)
    paint={}
    for y,lo,hi in ((8,19,61),(15,0,17),(24,19,61)):
        for x in range(lo,hi):
            if (x,y) in CROSS or (38<=x<=41 and y!=15): continue
            paint[x,y]='cycle_mid_N'
    # East track is three tiles wide; place its centre at x=62.5,
    # not at x=62. The opposite-direction halves are the same width.
    for x in (18,40,62):
        for y in range(9,23):
            if (x,y) in CROSS|CONFLICTS or (x==18 and y in (14,15)): continue
            paint[x,y]='cycle_offset_W' if x==62 else 'cycle_mid_W'
    # Match the straight dividers to the curved centre of the right lane
    # on all four bends. No invented kerbs intrude into the middle of a T.
    bends={}
    for corner,x,y,offset in [('NW',18,8,0),('SW',18,23,0),
                              ('NE',61,8,16),('SE',61,23,16)]:
        for ix in range(3):
            for iy in range(2):
                key=f'curve_{corner}_{offset}_{ix}_{iy}'
                if key in kit.TILES and (x+ix,y+iy) in TRACK:
                    bends[x+ix,y+iy]=key
    result+=kit.layer("CycleBendGuides",bends)
    # A small arrow accompanies one occasional broadside bicycle glyph.
    # Two-way tracks mark BOTH directions; the emblem remains legible.
    for x,y in ((4,14),(22,7),(32,7),(53,7),(23,23),(47,23)):
        paint[x,y]='bike_W'
        paint[x+2,y+1]='bike_E'
    for x,y in ((17,10),(39,14),(61,13),(61,19)):
        if (x,y) not in CONFLICTS|CROSS: paint[x,y]='bike_S'
        xr=63 if x==61 else x+1
        if (xr,y+1) not in CONFLICTS|CROSS: paint[xr,y+1]='bike_N'
    for x,y,d in [(4,13,'E'),(24,10,'W'),(34,10,'W'),(45,10,'W'),(55,10,'W'),
                  (25,12,'E'),(36,12,'E'),(47,12,'E'),(54,12,'E'),
                  (24,20,'W'),(31,22,'E'),(47,20,'W'),(54,22,'E'),
                  (20,15,'S'),(22,18,'N'),(42,18,'S'),(58,15,'S'),(60,19,'N')]:
        paint[x,y]='small_arrow_'+d
    for x,y in [(8,11),(31,10),(53,11),(48,22),(65,19),(12,26)]:
        if (x,y) not in CROSS|CONFLICTS: paint[x,y]='utility_cover'
    result+=kit.layer("BicycleStencilsAndMotorMarkings",paint)
    bays={}
    for x0,y0,x1,y1 in POCKETS:
        for x,y in cells(x0,y0,x1,y1):
            bays[x,y]='stall_'+('V' if x1-x0==1 else 'H')
    result+=kit.layer("OffLineParkingStalls",bays)
    result+=kit.layer("LowerEdgeDrain",{(x,27):'terrace_cap' for x in range(W)})
    result+=native.layer("LowerRoadBalustrade",{(x,27):(1,3) for x in range(W)})
    return result


# (post centre, base, width, depth) in native pixels; shadows never block.
# Feet have 5px clearance in street_walk. A* sees the same edges as keyboard.
SIGNS = [(303,559),(1036,202),(1524,842),(2114,682)]
SIGNALS = [(341,379),(856,219),(1643,218),(1421,499),(535,583),(889,800)]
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

    # Full-size storefront feet stop above the pedestrian bands. The island
    # bays are necessarily lower: a tall roof there would cover the upper walk.
    A=native.place
    out+=A('WesternSnackShop', 'Restaurant',-42,320)
    out+=A('ShibatiApartmentEdge','Mixed',180,320,flip=True)
    piece('RepairDoor',438,320)
    out+=txt('ServiceSign','修车',438,211,63,14,0)
    out+=A('GroceryAndHomes','Mixed',515,160)
    out+=A('NorthClockDistrict','Dept',748,160,tint='0.86,0.88,0.89,1')
    out+=A('LinjiangmenNeighbourTea','Mixed',1243,160,flip=True)
    out+=A('LinjiangmenEntrance','Metro',1436,161)
    out+=native.sign('LinjiangmenFascia','2  临江门',1453,53,167)
    out+=A('LinjiangmenBookAndGrocer','Dept',1682,160,tint='0.91,0.94,0.96,1')
    out+=A('CangbaiStreetFront','Restaurant',1981,160)
    out+=txt('ToClockSquare','解放碑  ↑',1152,133,121,15,0)
    for x, tint, flip in [(790,'0.90,0.92,0.96,1',False),(1011,'0.75,0.82,0.91,1',True),(1521,'0.86,0.87,0.91,1',False)]:
        out+=A('IslandMerchant'+str(x),'Market',x,603,flip=flip,tint=tint)
    out+=A('LowerServiceTerraceShop','Market',150,800,flip=True,tint='0.81,0.88,0.91,1')
    out+=A('CangbaiApproachShops','Mixed',2194,672,flip=True,tint='0.83,0.87,0.91,1')
    out+=native.prop('CliffPathEntrancePlanter',2337,719,384,0)
    out+=native.sign('CangbaiGateSign','洪崖洞  →',2416,674,112)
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
    for x,y in [(190,441),(1032,345),(1710,407),(1088,683),(1496,730)]:
        piece('Commuter' if x in (190,1510) else 'Cab',x,y, y in (345,683))
    piece('Northbound',701,492)
    piece('Southbound',1356,495)
    piece('Northbound',1919,492)
    for x in range(96,2350,192):
        piece('Eave',x,992)
    for i in range(6):
        piece(('FlowerWall','BrickEnd','BrickEnd')[i%3],2220,96*(i+1))
    piece('NightTree',2498,660)
    # Street furniture belongs outside active crossings and the parking surface.
    for k,(x,y) in enumerate(SIGNS):
        piece('Parking',x,y)
        out+=txt('ParkingText'+str(k),'P',x,y-81,26,17,0)
    piece('Sign',85,567)
    out+=txt('Direction','← 十八梯 · 火锅',85,485,118,14,0)
    return out


def marker(name, group, at):
    return f'[node name="{name}" type="Marker2D" parent="{group}"]\nposition = Vector2{at}\n\n'


def author(dest):
    art_deps=''.join(native.refs('FontFile' if k=='CentralFont' else 'Texture2D',k,p if p.startswith('res:') else native.ART+p+'.png') for k,p in native.CENTRAL.items())
    out=f'''[gd_scene format=3]

{kit.REF}
{shop.REF}
{native.refs("TileSet","CentralKit",native.KIT)}{native.refs("Texture2D","StreetProps",native.PROP)}{art_deps}[ext_resource type="PackedScene" path="res://scenes/chapter_09_chongqing/parts/hongyadong_upper_skyline.tscn" id="East"]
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
polygon = PackedVector2Array(0,-128,{W*S},-128,{W*S},992,0,992)
color = Color(0.54,0.61,0.67,1)

[node name="SkylineWest" parent="Environment" instance=ExtResource("West")]
position = Vector2(0,-116)

[node name="SkylineEast" parent="Environment" instance=ExtResource("East")]
position = Vector2(1220, -68)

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
        "SpawnPoints":{"from_food_lane":(106,562),"from_clock":(1162,192),"from_hongyadong":(2474,699),
                       "from_jiaochangkou":(1536,195)},
        "Exits":{"to_food_lane":(122,564),"to_clock":(1152,168),"to_hongyadong":(2516,693),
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
    dest.write_text(out.rstrip()+"\n")


if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--out',type=Path,required=True)
    ap.add_argument('--replace',action='store_true')
    args=ap.parse_args()
    if args.out.exists() and not args.replace:ap.error('output already exists')
    kit.grounds()
    kit.lines()
    kit.junction_kit()
    author(args.out)
