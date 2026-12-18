"""Editor-side bake of the Huangshan river road. Write to an explicit empty directory.

Native editable scene geometry; tiled sample art is extracted at 1:1 from existing
32px atlases. No script runs in the game. Review and copy staged outputs deliberately.
"""
import argparse
from pathlib import Path
from math import hypot
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
P = "assets/art/tilesets/huangshan"
S = "scenes/chapter_05_huangshan/road_river_descent.tscn"
W,H = 3072,1120
KNOTS = [(0,338),(228,338),(555,230),(772,236),(990,540),(1160,691),
         (1490,692),(1780,406),(1985,430),(2220,696),(2440,868),(2650,893),
         (2856,800),(3072,800)]
out = argparse.ArgumentParser()
out.add_argument("--output-dir", type=Path, required=True)
stage = out.parse_args().output_dir
if stage.resolve() == ROOT or (stage.is_dir() and any(stage.iterdir())):
    raise SystemExit("Use an empty staging directory, not the game root.")
(stage/P).mkdir(parents=True)
(stage/S).parent.mkdir(parents=True)
atlases = {
    "Road": ("wuhan_galleries.png", 0, 3),
    "Verge": ("hangzhou_courtyard.png", 9, 0),
    "Grass": ("hangzhou_courtyard.png", 4, 0),
    "Water": ("hangzhou_native.png", 0, 0),
    "Stone": ("hangzhou_courtyard.png", 1, 0),
}
for key,(name,x,y) in atlases.items():
    im=Image.open(ROOT/"assets/art/tilesets"/name)
    im.crop((32*x,32*y,32*(x+1),32*(y+1))).save(stage/P/(key.lower()+".png"))

def yc(x):
    for i,((a,u),(b,v)) in enumerate(zip(KNOTS,KNOTS[1:])):
        if x<=b:
            t = max(0,min(1,(x-a)/(b-a)))
            if i == 0: va=0
            else: va=(v-KNOTS[i-1][1])/(b-KNOTS[i-1][0])
            if i+2 == len(KNOTS): vb=0
            else: vb=(KNOTS[i+2][1]-u)/(KNOTS[i+2][0]-a)
            return ((2*t**3-3*t*t+1)*u+(t**3-2*t*t+t)*(b-a)*va
                    +(-2*t**3+3*t*t)*v+(t**3-t*t)*(b-a)*vb)
    return KNOTS[-1][1]

def edge(x,width,side):
    y=yc(x)
    slope=(yc(x+3)-yc(x-3))/6
    n=hypot(1,slope)
    return (x-width*side*slope/n,y+width*side/n)

def pts(points): return ", ".join(f"{v:.1f}" for p in points for v in p)

res={k:f"{P}/{k.lower()}.png" for k in atlases}
res.update(Rock="assets/art/tilesets/huangshan_ascent.png",
           Furniture="assets/art/tilesets/hangzhou_courtyard.png",
           )
scene="[gd_scene format=3]\n"
for k,v in res.items(): scene+= f'\n[ext_resource type="Texture2D" path="res://{v}" id="{k}"]'
scene+="\n"
nodes=[]
subs=[]
def node(name,typ,parent="Environment",lines=""):
    nodes.append(f'\n[node name="{name}" type="{typ}"'+(f' parent="{parent}"' if parent else "")+f']\n{lines}\n')

node("road_river_descent","Node2D","",f'texture_filter = 1\nmetadata/world_width = {W}\nmetadata/world_height = {H}\nmetadata/native_region = true\nmetadata/native_click_navigation = true')
node("Environment","Node2D",".")
node("Collisions","Node2D",".")
node("SpawnPoints","Node2D",".")
node("Objectives","Node2D",".")

def polygon(name,key,vertices,z,mod="1, 1, 1, 1"):
    node(name,"Polygon2D",lines=f'''z_index = {z}
texture_repeat = 2
texture = ExtResource("{key}")
polygon = PackedVector2Array({pts(vertices)})
color = Color({mod})''')

polygon("ValleyGround","Grass",[(0,0),(W,0),(W,H),(0,H)],-18,"0.83, 0.86, 0.81, 1")
def land_shelf(name,path,texture,mod,z):
    polygon(name,texture,path,z,mod)
land_shelf("UpperPineSlope",[(0,0),(1530,0),(1495,258),(1174,391),(943,305),(740,119),(415,180),(149,222),(0,208)],"Verge","0.72, 0.77, 0.75, 1",-17)
land_shelf("PineBowl",[(474,388),(653,330),(766,368),(939,584),(1061,780),(1354,812),(1355,1120),(422,1120)],"Verge","0.83, 0.88, 0.83, 1",-17)
land_shelf("EastGraniteBench",[(1525,0),(2280,0),(2490,210),(2514,354),(2468,438),(2350,495),(2220,413),(2030,311),(1730,303),(1550,362)],"Verge","0.77, 0.84, 0.81, 1",-17)
# Broad earth pockets, bounded by the ridge toes and separated from asphalt.
land_shelf("SouthScree",[(485,495),(623,396),(754,402),(871,602),(922,753),
                       (814,794),(683,757),(557,679),(485,558)],"Verge","0.93,0.94,0.92,1",-16)
land_shelf("NorthRidgeFoot",[(971,317),(1032,229),(1170,221),(1230,312),(1272,402),
                           (1204,480),(1109,493),(1045,451),(1006,383)],"Verge","0.96,0.98,0.97,1",-16)

def river_strip(margin):
    b=[(0,985),(389,921),(620,933),(836,982),(1072,1053),(1186,1008),
       (1294,881),(1516,847),(1720,780),(1845,672),(1982,623),(2108,764),
       (2240,869),(2320,991),(2490,1041),(2737,1053),(2936,965),(W,962)]
    return [(x,y+margin) for x,y in b]+[(W,H),(0,H)]
polygon("RiverGravelBank","Stone",river_strip(-12),-16,"0.61, 0.69, 0.66, 1")
polygon("RiverShallows","Water",river_strip(3),-15,"0.87, 1, 0.99, 1")
polygon("RiverCurrent","Water",river_strip(18),-14,"0.70, 0.89, 0.93, 1")

xs=list(range(0,W+1,8))
def strip(width):
    return [edge(x,width,-1) for x in xs]+[edge(x,width,1) for x in reversed(xs)]
polygon("CrushedStoneShoulders","Stone",strip(80),-13,"0.81, 0.77, 0.69, 1")
polygon("AsphaltEdge","Road",strip(71),-12,"0.72, 0.76, 0.79, 1")
polygon("Asphalt","Road",strip(67),-11)
for side,name in [(-1,"NorthFogLine"),(1,"SouthFogLine")]:
    node(name,"Line2D",lines=f'''z_index = -10
points = PackedVector2Array({pts(edge(x,61,side) for x in xs)})
width = 2.0
default_color = Color(0.70, 0.70, 0.63, 1)''')
# Distances rather than uniform x spacing keep dashes short around bends.
distance=0
dash=[]
index=0
last=(0,yc(0))
for x in range(1,W):
    now=(x,yc(x))
    distance+=hypot(now[0]-last[0],now[1]-last[1]);last=now
    if distance%67<24: dash.append(now)
    elif len(dash)>1:
        node(f"Centre{index}","Line2D",lines=f'''z_index = -10
points = PackedVector2Array({pts(dash[::3]+dash[-1:])})
width = 2.0
default_color = Color(0.80, 0.73, 0.43, 1)''')
        dash=[];index+=1

def sprite(name,key,x,y,region,offset,flip=False,scale=1,z=-2,mod="1,1,1,1"):
    node(name,"Sprite2D",lines=f'''position = Vector2({x}, {y})
z_index = {z}
texture = ExtResource("{key}")
offset = Vector2({offset[0]}, {offset[1]})
region_enabled = true
region_filter_clip_enabled = true
region_rect = Rect2({", ".join(map(str,region))})
flip_h = {str(flip).lower()}
scale = Vector2({scale},{scale})
modulate = Color({mod})''')
# Distinct clusters at inside/outside bends, no repeated road furniture row.
pine=[(0,0,224,160),(224,0,128,128),(352,0,128,128)]
rock=[(0,160,96,96),(96,160,96,96),(192,160,96,96)]
for i,(x,y,k,flip) in enumerate([
    (139,185,0,False),(315,456,1,True),(487,111,2,False),(659,410,0,False),
    (827,653,1,False),(1054,446,0,True),(1284,507,2,False),(1469,418,1,True),
    (1670,249,0,False),(1908,236,2,True),(2134,311,1,False),(2299,438,0,True),
    (2500,644,2,True),(2795,611,0,False),(2977,646,1,True)]):
    a=pine[k];sprite(f"Pine{i}","Rock",x,y,a,(0,-a[3]//2),flip)
for i,(x,y,k,flip) in enumerate([
    (90,200,0,False),(242,197,1,False),(355,506,2,True),(420,491,0,True),
    (487,140,1,False),(630,446,2,True),(749,426,1,False),(892,734,2,False),
    (967,396,0,False),(993,431,1,True),(1139,461,2,False),(1324,904,0,True),
    (1532,391,2,False),(1631,351,1,True),(1757,240,0,False),(1841,246,1,True),
    (2084,331,2,False),(2255,438,1,False),(2346,523,0,True),(2406,571,1,True),
    (2620,720,2,False),(2720,694,1,False),(2892,601,0,False),(3060,692,2,True)]):
    a=rock[k];sprite(f"Granite{i}","Rock",x,y,a,(0,-a[3]//2),flip,z=-3)
# Reuse contiguous granite ledges: neighbouring pieces share the same head
# and their top joints sit under the crest/pines, not isolated like stickers.
for i,(x,y,flip) in enumerate([(626,471,False),(699,477,False),(773,512,True),
                              (1070,434,False),(1142,450,False),(1210,441,True),
                              (1676,238,False),(1750,233,False),(1828,248,True),
                              (2255,428,False),(2334,472,False)]):
    sprite(f"HighRockFace{i}","Rock",x,y,(294,515,82,124),(0,-62),flip,z=-5,mod="0.85,0.91,0.87,1")
for i,(x,y,flip) in enumerate([(1258,902,True),(1540,810,False),(2016,636,True),(2700,1021,False)]):
    sprite(f"Willow{i}","Furniture",x,y,(96,384,96,128),(0,-64),flip,z=-3)
for i,(x,y,flip) in enumerate([(1904,791,False),(2685,1092,True)]):
    sprite(f"Skiff{i}","Furniture",x,y,(288,384,128,64),(0,-32),flip,.5,z=-5)
for i,(x,y,flip) in enumerate([(1904,586,False),(2203,521,True),(2809,604,False),(2942,587,True)]):
    sprite(f"HuiVillage{i}","Furniture",x,y,(384,512,128,64),(0,-32),flip,z=-3)

# Compute legal corridor spans from the same authored edge the player sees.
# Rectangles match LocationHost's native path solver. No runtime mask.
lo=[edge(x,68,-1) for x in xs]
hi=[edge(x,68,1) for x in xs]
def interpolate(poly,x):
    for a,b in zip(poly,poly[1:]):
        if min(a[0],b[0])<=x<=max(a[0],b[0]) and abs(a[0]-b[0])>0.0001:
            return a[1]+(b[1]-a[1])*(x-a[0])/(b[0]-a[0])
    return poly[0 if x<poly[0][0] else -1][1]
def blocker(name,x,y,w,h):
    subs.append(f'\n[sub_resource type="RectangleShape2D" id="{name}"]\nsize = Vector2({w:.1f}, {h:.1f})\n')
    node(name,"StaticBody2D","Collisions",f'position = Vector2({x+w/2:.1f}, {y+h/2:.1f})\ncollision_layer = 1\ncollision_mask = 0')
    node("Shape","CollisionShape2D","Collisions/"+name,f'shape = SubResource("{name}")')
for x in range(0,W,48):
    width=min(48,W-x)
    units=(x,x+width/2,x+width)
    upper=max(interpolate(lo,k) for k in units)
    lower=min(interpolate(hi,k) for k in units)
    assert lower-upper>=76,(x,upper,lower)
    blocker(f"Above{x}",x,0,width,upper)
    blocker(f"Below{x}",x,lower,width,H-lower)
node("Arrival","Marker2D","SpawnPoints",f"position = Vector2(80, {yc(80):.1f})")
node("Next","Marker2D","Objectives",f"position = Vector2(2980, {yc(2980):.1f})")
(stage/S).write_text(scene+"".join(subs)+"".join(nodes))
