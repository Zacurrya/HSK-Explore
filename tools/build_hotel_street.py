#!/usr/bin/env python3
"""Explicit editor-time authoring for the hotel's Huangpu block, not game code.

Construct editable 3D scenes and a zero-gutter 32px paving atlas. A repeated
profile is a reusable architectural assembly, not a separate viewport. The
native two-dimensional street keeps all original interaction coordinates.
"""
from pathlib import Path
from random import Random
from math import cos, radians, sin, sqrt
from itertools import count
from base64 import b64encode
from struct import pack
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CHAPTER = ROOT / "scenes/chapter_02_shanghai"
PARTS = CHAPTER / "parts"
MODELS = ROOT / "assets/art/models/shanghai/hotel_street"
MODELS.mkdir(parents=True, exist_ok=True)
rng = Random(711)
SIN, COS = sin(radians(18)), cos(radians(18))


def v3(*xyz):
    return "Vector3(" + ", ".join(f"{x:.5f}" for x in xyz) + ")"


def color(hexcode):
    return "Color(" + ", ".join(f"{int(hexcode[i:i+2],16)/255:.5f}" for i in (0,2,4)) + ", 1)"


class Model:
    def __init__(self, name):
        self.name = name
        self.resources = {}
        self.nodes = []
        self.ids = count()
        self.parent = "."
        self.layer = 1

    def material(self, tint, glowing=False):
        key = f"M_{tint}_{int(glowing)}"
        # A directional key shades the masses by angle; amber glass remains legible at night.
        if key not in self.resources:
            self.resources[key] = ([f'[sub_resource type="StandardMaterial3D" id="{key}"]',
                                    "roughness = 0.89", f"albedo_color = {color(tint)}"] +
                                   (["shading_mode = 0"] if glowing else []) + [""])
        return key

    def shape(self, tag, kind, props, x,y,z, w,h,d, tint, roll=0, yaw=0, glowing=False):
        name = str(tag) + str(next(self.ids))
        key = kind + str(abs(hash(props)))
        self.resources[key] = [f'[sub_resource type="{kind}" id="{key}"]', *props, ""]
        m = self.material(tint,glowing)
        self.nodes += [f'[node name="{name}" type="MeshInstance3D" parent="{self.parent}"]',
                       f"position = {v3(x/32,y/32/COS,z/32)}",
                       f'rotation_degrees = {v3(0,yaw,roll)}',
                       f'layers = {self.layer}', 'cast_shadow = 0', f'mesh = SubResource("{key}")',
                       f'material_override = SubResource("{m}")', ""]

    def box(self, tag, x,y,z, w,h,d, col, roll=0, yaw=0, glowing=False):
        self.shape(tag, "BoxMesh", ("size = "+v3(w/32,h/32/COS,d/32),),x,y,z,w,h,d,col,roll,yaw,glowing)

    def taper(self, tag, x,y,z, low, high, h, col, roll=0, sides=8,yaw=0):
        self.shape(tag, "CylinderMesh", (f"top_radius = {high/32:.5f}", f"bottom_radius = {low/32:.5f}",
                   f"height = {h/32/COS:.5f}", f"radial_segments = {sides}", "rings = 0"),x,y,z,0,h,0,col,roll,yaw)

    def orb(self, tag, x,y,z, w,h,d, col, yaw):
        # The icosphere silhouette reads as leaf clusters, not a single triangular crown.
        name = str(tag) + str(next(self.ids))
        key = "LeafCluster"
        self.resources[key] = [f'[sub_resource type="SphereMesh" id="{key}"]',
                               "radius = 0.5", "height = 1.0", "radial_segments = 7","rings = 3",""]
        mat = self.material(col)
        self.nodes += [f'[node name="{name}" type="MeshInstance3D" parent="{self.parent}"]',
                       f"position = {v3(x/32,y/32/COS,z/32)}", f"scale = {v3(w/32,h/32/COS,d/32)}",
                       f"rotation_degrees = {v3(12,yaw,7)}", f"layers = {self.layer}",'cast_shadow = 0',
                       f'mesh = SubResource("{key}")', f'material_override = SubResource("{mat}")', ""]

    def save(self):
        # IDs are normalized to insertion order, independent of Python's hash seed.
        nodes = "\n".join(self.nodes)
        names = {k:f"Mesh_{i}" for i,k in enumerate(self.resources)
                 if k.startswith(("BoxMesh","CylinderMesh"))}
        out = ['[gd_scene format=3]',""]
        for key,resource in self.resources.items():
            out += [line.replace(f'"{key}"',f'"{names.get(key,key)}"') for line in resource]
        for key,name in names.items():
            nodes = nodes.replace(f'"{key}"',f'"{name}"')
        out += [f'[node name="{self.name}" type="Node3D"]',"",nodes]
        (MODELS/(self.name+".tscn")).write_text("\n".join(out))


def pane(m, x,y,z, w,h, frame, warm, pair=False):
    m.box("Lintel",x,y+h/2+2,z+3,w+10,4,8,frame)
    m.box("Inset",x,y,z,w+2,h+2,6,"252b37")
    m.box("Glass",x,y,z+4,w-4,h-4,2,warm,glowing=True)
    # Keep reflections inside the opening. At game scale the old raised,
    # rotated slabs read as floating polygons that crossed the jambs.
    cool = warm in ("344960","5f6770","455d76","5e6f74","64828c")
    glint = "7890a0" if cool else "caa67c"
    m.box("UpperGlassReflection",x-w*.24,y+h*.16,z+5.25,max(1.5,w*.15),1.4,.5,glint,glowing=True)
    m.box("RainGlint",x-w*.31,y-h*.05,z+5.25,1.2,max(2.0,h*.27),.5,glint,glowing=True)
    m.box("Sill",x,y-h/2-2,z+5,w+8,4,12,frame)
    m.box("Mullion",x,y,z+8,2,h,2,frame)
    if pair:
        m.box("Transom",x,y+h*.23,z+8,w,2,2,frame)
        m.box("WindowShade",x,y+h*.34,z+7,w,5,1,"56606c")


def pilaster(m,x,y,z,h,body,cap):
    m.box("Pier",x,y,z,13,h,20,body)
    for dy in [-(h/2-5),h/2-4]:
        m.box("Cap",x,y+dy,z+3,18,7,24,cap)
    m.box("Rebate",x-4,y,z+11,3,h-13,2,cap)


def arch(m,x,y,z,rad,ring,col):
    # Nearly touching short voussoirs preserve a rounded stone lintel
    # rather than leaving silhouetted gaps between faceted loose blocks.
    for i in range(19):
        angle = i*10
        theta=radians(angle)
        width=max(ring,2*rad*sin(radians(5))+.4)
        m.box("Voussoir",x+rad*cos(theta),y+rad*sin(theta),z,width,7,12,col,
              roll=angle-90)


def canopy(m,x,y,w,z,body,lit):
    m.box("Canopy",x,y,z,w,8,54,body)
    m.box("DripRail",x,y+2,z+27,w+3,4,3,"ae9e87")
    m.box("LightSlot",x,y-4,z+12,w-14,2,16,lit,glowing=True)
    for xx in [-w/2+10,w/2-10]:
        m.box("Stay",x+xx,y+11,z-2,3,25,6,"655951",roll=-16)


def hotel():
    m=Model("RiverHotel")
    b=m.box
    b("RearMass",0,98,-44,426,204,85,"3d4251")
    b("StonePodium",0,42,-29,416,84,53,"767568")
    b("SteppedTower",0,138,-30,368,156,62,"979083")
    b("Penthouse",0,206,-45,298,30,53,"545869")
    for y,w,z,h in [(71,426,0,6),(87,405,1,4),(122,386,1,6),(165,387,1,7),(186,387,2,5),(193,376,3,6),(214,316,-13,8)]:
        b("Cornice",0,y,z,w,h,14,"b7a98d")
        b("Recess",0,y-h*.6,z+2,w,2,12,"626164")
    for x in [-178,-151,-103,-56,56,103,151,178]:
        pilaster(m,x,120,1,101,"a49a85","c0af93")
    for i,x in enumerate([-156,-126,-80,-33,33,80,126,156]):
        for j,y in enumerate([101,141,171]):
            tint=("d1a667","344960","5f6770")[(i+j*2)%3]
            pane(m,x,y,4,18 if i in (0,7) else 28,21,"827a71",tint,True)
            b("InsetLintel",x,y+14,5,31,3,8,"a7a08d")
    for x in [-205,-122,122,205]:
        pilaster(m,x,35,7,70,"918d80","b2a79a")
    for x in [-164,-92,92,164]:
        pane(m,x,46,3,41,48,"8a776a","c99559" if x in (-164,92) else "896a55",True)
        b("ApronMosaic",x,12,9,49,13,8,"514c53")
        for j in [-16,-8,8,16]:
            b("ArtDecoGrille",x+j,43,14,1.5,38,2,"b49369")
            b("LatticeStep",x+j/2,59+abs(j)/4,15,3,12,2,"c4a574")
        b("UpperGlazingWarmth",x,38,8,35,1.8,1,"f4c580",glowing=True)
        b("LowerGlazingWarmth",x,31,8,35,1.8,1,"c88e56",glowing=True)
        for j in range(-14,15,6):
            b("StoneCarving",x+j,12,15,3,7,2,"84766c")
    b("Portal",0,43,10,114,87,26,"6c5951")
    b("LobbyAmber",0,28,27,90,58,8,"d49f64",glowing=True)
    b("PortalDepth",0,26,32,78,53,7,"4a5361")
    b("DoorPanel",-19,24,36,34,46,3,"728a8b",glowing=True)
    b("DoorPanel",19,24,36,34,46,3,"829994",glowing=True)
    for xx,y,sheen in [(-19,0,"91a8a5"),(19,-2,"9eafaa")]:
        b("DoorSkySheen",xx,39+y,37.7,24,3,0.6,sheen,glowing=True)
        b("DoorRainTrace",xx-9,27+y,37.7,1.8,15,0.6,sheen,glowing=True)
        b("DoorLowSheen",xx+3,12+y,37.7,12,1.2,0.6,sheen,glowing=True)
    for x in [-44,-2,2,44]:
        b("BronzeFrame",x,25,40,3,51,4,"d2ad73")
    for x in [-8,8]:
        b("Pull",x,24,43,3,14,3,"f0c98c",glowing=True)
    b("Threshold",0,2,36,102,4,50,"a19786")
    canopy(m,0,61,142,17,"5b5458","eec38a")
    b("HotelPlaque",0,84,38,104,22,8,"263043")
    for x in [-50,50]:
        b("PlaqueTrim",x,84,43,2,20,2,"af966f")
    for x in [-130,-56,56,130]:
        b("BronzeFlute",x,125,16,3,79,3,"ab9471",glowing=True)
    for i in range(1,6):
        for k in [-1,1]:
            b("Sunburst",k*(12+i*5),69+i*1.4,44,2,8+i,3,"c3a578",roll=-k*(11+i*6),glowing=True)
    b("LightRibbon",0,57,46,130,2,6,"e9b373",glowing=True)
    for x in [-168,-91,91,168]:
        b("AmberSill",x,20,18,44,3,9,"b78c5e",glowing=True)
    for x in [-62,62]:
        b("Sconce",x,38,30,5,20,9,"e8b278",glowing=True)
        b("SconceFrame",x,48,30,9,4,13,"7c614a")
    m.save()


def row_shop(name, variant, body, brick, trim, awning, glow):
    m=Model(name)
    b=m.box
    w=154
    roof=143+variant*8
    b("Masonry",0,roof/2,-31,w,roof,70,body)
    b("UpperStorey",0,roof-27,-20,w-4,53,58,body)
    for x in [-71,71]:
        b("RainPipe",x,roof*.57,17,3,roof-22,4,"42515b")
        b("CornerStone",x,roof-12,16,14,15,14,trim)
    if variant==0:
        for side in [-1,1]:
            b("RoofRake",side*40,roof+12,-7,82,7,68,"5e5a58",roll=-side*12)
        for y,w2 in [(roof+4,89),(roof+11,67),(roof+16,39),(roof+20,17)]:
            b("SteppedGable",0,y,15,w2,5,12,trim)
    if variant==2:
        for x in [-51,-26,26,51]:
            b("BrickParapetPier",x,roof+6,-3,9,18,17,brick)
        for x in [-40,0,40]:
            b("RoofScreen",x,roof+5,-12,30,10,4,body)
    if variant==3:
        for i in range(3):
            b("BakeryRoofTerrace",0,roof+5+i*5,3,(142-i*35),6,23,brick)
        b("BakeryFascia",0,41,37,96,2,7,"cf9f76")
    if variant==1:
        for x in [-32,32]:
            b("WindowBox",x,roof-44,26,37,6,13,awning)
            for j in range(-14,15,7):
                m.orb("PottedLeaves",x+j,roof-39,27,11,10+j%3,11,"667a6b",17*j)
    for y in range(76,roof-5,7):
        b("RecessedBrickCourse",0,y,11,w-4,1,2,brick)
        for x in range(-68+(y%2)*5,69,18):
            b("StaggeredHeaders",x,y+3,11,1,5,2,brick)
    b("Kerb",0,5,12,w,7,33,trim)
    for y in [61,72,roof-2]:
        b("StoneBand",0,y,9,w+4,5,22,trim)
    b("RoofLip",0,roof+4,-9,w+5,6,61,brick)
    b("RoofService",27,roof+17,-24,42,26,18,body)
    for x in [-50,0,50]:
        pane(m,x,roof-26,13,27,23,trim,("455d76" if x else "c99458"),True)
        b("BladeSill",x,roof-42,21,38,3,22,trim)
        if variant%2:
            arch(m,x,roof-19,13,18,4,trim)
    for x in [-72,72]:
        pilaster(m,x,35,9,64,body,trim)
    b("Reveal",0,25,4,w-25,52,13,"2c323a")
    for x in [-44,42]:
        pane(m,x,30,12,43,37,trim,glow,True)
        for u in range(-15,16,8):
            b("DisplayObjects",x+u,17+(u%3),17,6,11,4,body)
            b("DisplayGlint",x+u,22+(u%3),18,5,2,3,"e5c599",glowing=True)
        b("BackdropCurtain",x,44,16,35,5,5,awning)
    b("Door",0,23,12,29,46,9,"555b61")
    b("InnerDoor",0,28,18,18,31,2,glow,glowing=True)
    b("KickPlate",0,7,19,21,9,4,body)
    b("Grip",6,22,20,3,9,3,trim)
    canopy(m,0,56,w-8,14,awning,"d2ab81")
    for y in [53,58]:
        b("AwningTrim",0,y,42,w-5,2,3,trim)
    b("NamePlate",0,72,44,w-23,17,5,"27313c")
    for side in [-1,1]:
        b("WindowLantern",side*62,48,39,8,12,7,"e8b379",glowing=True)
        b("LanternHousing",side*62,54,40,11,3,9,"6b584c")
    m.save()


def lane_gate():
    m=Model("ShikumenLane")
    b=m.box
    b("InteriorLane",0,51,-68,98,103,5,"273140")
    for x in [-44,44]:
        b("RecedingAlley",x,38,-37,5,76,65,"48505b")
    for x in [-34,34]:
        b("LaneGroundReflect",x,1,-33,14,2,60,"56616b")
    b("BackWindow",0,42,-62,61,46,5,"665d51")
    b("CafeWindow",0,33,-52,63,28,6,"aa845f",glowing=True)
    b("CoffeeCounter",0,18,-45,68,9,16,"514749")
    for x in [-21,-9,14,24]:
        b("Cup",x,27,-39,5,5,5,"d7bd9c",glowing=True)
        b("CupHandle",x+3,27,-36,2,3,3,"b79776")
    b("BrickBay",0,112,-18,158,61,56,"825f5a")
    for x in [-66,66]:
        b("BrickWing",x,44,-18,25,92,55,"815b56")
        pilaster(m,x*.78,31,16,62,"aaa397","c8b699")
    for y in range(82,141,6):
        if y>=84:
            for x in (-65,65) if y<111 else (0,):
                b("BrickJoint",x,y,12,27 if x else 156,1,3,"6d4f4c")
    arch(m,0,59,19,58,10,"b7ab97")
    arch(m,0,59,22,44,7,"877d73")
    b("GableBand",0,143,11,170,6,25,"c1ae94")
    b("RoofCap",0,148,9,175,6,28,"4e4b54")
    for x in [-24,24]:
        pane(m,x,112,14,28,22,"b6a68f","5e6f74",True)
    b("InteriorLight",0,65,-49,26,10,8,"d9ac6b",glowing=True)
    b("InsetPlaque",0,122,21,19,21,6,"a08871")
    for x in [-40,40]:
        b("CornerStoneBase",x,12,28,12,16,22,"96968d")
        for y in [9,21,33,45]:
            b("StoneBanding",x,y,27,11,1.8,12,"756f68")
    for y in [152,156,161]:
        b("GateRoofShadow",0,y,-3,164-(y-151)*3,3,43,"4c505b")
    for x in [-59,59]:
        b("LaneLantern",x,44,27,6,11,8,"d9aa77",glowing=True)
    b("Footing",0,3,19,155,6,44,"8b8985")
    for i in range(5):
        b("EntryTreads",0,2,-2-i*8,113-i*7,3,4,"686d70" if i%2 else "777b7b")
    m.save()


def seven():
    m=Model("SevenEleven")
    b=m.box
    b("UpperResidentialCore",0,108,-21,155,105,64,"5e7785")
    for y in range(92,161,8):
        b("TileCourse",0,y,13,154,1,6,"485d6b")
    for x in [-47,0,47]:
        pane(m,x,126,13,30,32,"8d9088","64828c" if x<10 else "b99670",True)
        b("MetalBalcony",x,107,19,38,3,24,"b2a99a")
        for j in range(-17,18,5):
            b("Balustrade",x+j,113,28,1,8,3,"767a7b")
    b("RoofTrim",0,163,5,162,8,28,"9c9e99")
    b("GroundFloor",0,37,-5,156,75,47,"7c8480")
    b("GlazingRun",0,24,24,142,49,4,"293e4b")
    for x in [-48,48]:
        b("Inside",x,26,26,48,46,3,"cdbb88",glowing=True)
        for shelf in [14,24,34]:
            b("Shelf",x,shelf,28,43,2,4,"566973")
            for j in range(-18,19,5):
                b("Product",x+j,shelf+3,32,3,4+j%3,2,["8aa69d","e59a64","b58155","d8bc92"][j%4],glowing=True)
        b("DisplayGlassRain",x-18,33,34,1.2,15,.6,"c1cabc",glowing=True)
        b("DisplayGlassSheen",x-10,43,34,11,1.4,.6,"b4c1ae",glowing=True)
    for x in [-12,12]:
        b("InnerDoor",x,25,30,22,49,3,"b9d1bd",glowing=True)
        b("DoorGlassRain",x-6,33,33,1.2,16,.6,"d4dccc",glowing=True)
        b("DoorGlassSheen",x,43,33,13,2,.6,"cad8c8",glowing=True)
        b("DoorStripe",x,26,34,22,3,2,"488a71",glowing=True)
    for x in [-73,-25,0,25,73]:
        b("Mullion",x,26,35,3,50,4,"738278")
    b("DoorThreshold",0,4,31,60,4,51,"bbcbb9")
    b("EdgeCanopy",0,72,20,162,26,45,"e0dfc6",glowing=True)
    b("EntranceUnderglow",0,56,38,160,4,22,"afcbb9",glowing=True)
    for y,c in [(81,"f6a250"),(63,"4d9e79"),(59,"c85c45")]:
        b("Band",0,y,45,163,3,3,c,glowing=True)
    b("NamePlate",0,74,49,96,16,3,"264944")
    m.save()


def tree(i):
    m=Model("PlaneTree"+str(i))
    # Flaking bark, three main forks, asymmetric summer crowns.
    t=m.taper
    t("Trunk",0,31,0,9,5,61,"938c7d",yaw=18+i*21)
    t("Fork",-13,56,-3,4.5,2.0,33,"958775",roll=35, sides=6)
    t("Fork",10,58,0,4.7,2.5,36,"a19886",roll=-28,sides=6)
    t("Fork",3,62,9,4,1.7,28,"a4917d",roll=-15,sides=6)
    for k in range(21):
        x,y = rng.uniform(-4.8,4.8),rng.uniform(5,53)
        m.box("MottledBark",x,y,6.5+min(2,abs(x)/3),rng.uniform(1.2,3),rng.uniform(3,10),
              1,["666767","c1af94","827b6e"][k%3],roll=rng.choice([-8,0,6]))
    pal=["203d40","31534d","3e6654","517763","6f8864","859876"]
    centres=[
      [(-44,83,-3),(-23,94,1),(2,104,-13),(30,89,8),(53,83,-2),(-11,79,11),(16,81,14)],
      [(-54,90,-9),(-31,102,-17),(-10,114,-5),(14,110,8),(36,102,3),(58,88,3),(-5,83,20),(25,85,11)],
      [(-52,87,-14),(-24,92,0),(-2,113,-12),(18,101,3),(41,92,8),(-11,79,19),(12,82,-3)],
    ][i]
    for x,y,z in centres:
        m.orb("CanopyBough",x,y,z,rng.uniform(33,47),rng.uniform(34,45),rng.uniform(26,47),
              pal[rng.randrange(0,3)],rng.uniform(-60,60))
        for j in range(10):
            m.orb("LeafCluster",x+rng.uniform(-16,15),y+rng.uniform(-9,19),z+rng.uniform(0,19),
                  rng.uniform(8,17),rng.uniform(6,14),rng.uniform(7,20),pal[rng.randrange(0,6)],
                  rng.uniform(-60,60))
    m.save()


# Positions are the original trunk coordinates. Reused in the visual overlay
# and as explicitly saved 2D blockers. Decorative poles are behind the threshold.
TREES=[(80,264),(208,232),(432,232),(560,264),
       (800,235),(960,235),(1120,235),(1440,235),(1600,235),(1760,235)]
ASSEMBLIES=[
    ("GablesWest","TeaHouse",-55,190), ("CourtyardGate","ShikumenLane",26,188),
    ("RiverHotel","RiverHotel",320,190), ("WestPorter","CornerBakery",612,190),
    ("NoodleShop","NoodleHouse",720,190), ("FlowerShop","FlowerShop",880,190),
    ("LaneGate","ShikumenLane",1040,186), ("BookShop","BookShop",1200,190),
    ("TeaShop","TeaHouse",1360,190), ("Bakery","CornerBakery",1520,190),
    ("SevenEleven","SevenEleven",1680,190), ("Pharmacy","Pharmacy",1840,190),
    ("FarEndBrick","BookShop",1942,186),
]
SIGNS=[
    ("Hotel",320,105,97,"RIVER HOTEL"),
    ("NoodleShop",720,118,114,"面馆  NOODLES"),
    ("FlowerShop",880,118,114,"花店  FLOWERS"),
    ("LaneGate",1040,112,109,"咖啡  COFFEE"),
    ("BookShop",1200,118,112,"书店  BOOKS"),
    ("TeaShop",1360,118,112,"茶馆  TEA"),
    ("Bakery",1520,118,112,"面包  BAKERY"),
    ("SevenEleven",1680,122,88,"7-ELEVEN"),
    ("Pharmacy",1840,118,119,"药店  PHARMACY"),
]


def court():
    # 640×360 orthographic stage, shared 2D viewport contract at 640×360.
    # Each original pixel-painted sprite has one saved native instance. At
    # runtime the actor's depth chooses which canvas holds the sprite.
    models = sorted({model for _,model,_,_ in ASSEMBLIES})
    ext = [
        '[gd_scene format=3]', "",
        '[ext_resource type="Script" path="res://scripts/chapter_02_shanghai/hotel_street_stage.gd" id="Stage"]',
        '[ext_resource type="Font" path="res://assets/art/ui/fonts/noto_sc.otf" id="Font"]'
    ]
    for model in models:
        ext.append(f'[ext_resource type="PackedScene" path="res://assets/art/models/shanghai/hotel_street/{model}.tscn" id="{model}"]')
    ext += ['[ext_resource type="Texture2D" path="res://assets/art/tilesets/hotel_street_details.png" id="WetMarks"]',
            '[ext_resource type="TileSet" path="res://assets/tilesets/hotel_street.tres" id="Paving"]',
            '[ext_resource type="Texture2D" path="res://assets/art/props/street_trees.png" id="PaintedFoliage"]', "",
            '[sub_resource type="Environment" id="RainLight"]', 'background_mode = 1',
            f'background_color = {color("1b283b")}', 'ambient_light_source = 2',
            f'ambient_light_color = {color("6d83b2")}', 'ambient_light_energy = 0.62',
            'reflected_light_source = 2', '',
            '[sub_resource type="World2D" id="TreeViewCanvas"]','resource_local_to_scene = true','',
            '[sub_resource type="RectangleShape2D" id="TrunkFoot"]', 'size = Vector2(22,18)', '']
    node = [
        '[node name="StreetDistrict" type="Node2D"]','texture_filter = 1','script = ExtResource("Stage")','',
        '[node name="BlueHour" type="ColorRect" parent="."]','offset_right = 1920.0',
        'offset_bottom = 360.0','mouse_filter = 2',f'color = {color("263344")}','',
        '[node name="Paving" type="TileMapLayer" parent="."]','tile_set = ExtResource("Paving")',
        f'tile_map_data = PackedByteArray("{paving_cells()}")','',
        '[node name="WetMarkings" type="Sprite2D" parent="."]',
        'centered = false','texture = ExtResource("WetMarks")','position = Vector2(0, 192)','',
        '[node name="Frame" type="SubViewportContainer" parent="."]','offset_right = 640.0',
        'offset_bottom = 360.0','mouse_filter = 2','stretch = true','stretch_shrink = 1','',
        '[node name="Back" type="SubViewport" parent="Frame"]','own_world_3d = true',
        'handle_input_locally = false','size = Vector2i(640, 360)','transparent_bg = true',
        'render_target_update_mode = 4','',
        '[node name="World" type="Node3D" parent="Frame/Back"]','',
        '[node name="Weather" type="WorldEnvironment" parent="Frame/Back/World"]',
        'environment = SubResource("RainLight")','',
        '[node name="Streetlight" type="DirectionalLight3D" parent="Frame/Back/World"]',
        'rotation_degrees = Vector3(-36, -31, 0)',f'light_color = {color("f8dfc3")}', 'light_energy = 0.70','',
        '[node name="SkyBounce" type="DirectionalLight3D" parent="Frame/Back/World"]',
        'rotation_degrees = Vector3(-54, 144, 0)',f'light_color = {color("8db2e6")}', 'light_energy = 0.32','',
    ]
    node += ['[node name="Camera" type="Camera3D" parent="Frame/Back"]',
             'rotation_degrees = Vector3(-18, 0, 0)','projection = 1','size = 11.25',
             'cull_mask = 3','current = true','',
             '[node name="Front" type="SubViewport" parent="."]','handle_input_locally = false',
             'world_2d = SubResource("TreeViewCanvas")','disable_3d = true','size = Vector2i(640, 360)',
             'transparent_bg = true','render_target_update_mode = 0','',
             '[node name="PaintedTrees" type="Node2D" parent="Front"]','',
             '[node name="Architecture" type="Node3D" parent="Frame/Back/World"]','',
             '[node name="PaintedTrees" type="Node2D" parent="."]','',
             '[node name="Footprints" type="Node2D" parent="."]','',
             '[node name="ShopNames" type="Node2D" parent="."]','']
    for name, model, x,y in ASSEMBLIES:
        node += [f'[node name="{name}" parent="Frame/Back/World/Architecture" instance=ExtResource("{model}")]',
                 f'position = {v3(x/32,0,(y-190)/(32*SIN))}','']
    for i,(x,y) in enumerate(TREES):
        source = i if i<4 else (i-4)%3
        node += [f'[node name="PlaneTree{i}" type="Sprite2D" parent="PaintedTrees"]','texture_filter = 1',
                 f'position = Vector2({x}, {y})','scale = Vector2(0.5, 0.5)','texture = ExtResource("PaintedFoliage")',
                 'centered = false','offset = Vector2(-128, -310)','region_enabled = true',
                 f'region_rect = Rect2({source*256}, 0, 256, 320)','region_filter_clip_enabled = true','']
    for i,(x,y) in enumerate(TREES):
        node += [f'[node name="Trunk{i}" type="StaticBody2D" parent="Footprints"]',
                 f'position = Vector2({x}, {y})','collision_layer = 0','collision_mask = 0','',
                 f'[node name="Shape" type="CollisionShape2D" parent="Footprints/Trunk{i}"]',
                 'shape = SubResource("TrunkFoot")','']
    for name,x,y,w,label in SIGNS:
        node += [f'[node name="{name}" type="Label" parent="ShopNames"]',
                 f'offset_left = {x-w//2}.0', f'offset_right = {x+w//2}.0',
                 f'offset_top = {y}.0',f'offset_bottom = {y+16}.0',
                 'mouse_filter = 2', 'theme_override_fonts/font = ExtResource("Font")',
                 'theme_override_font_sizes/font_size = 11',
                 'theme_override_colors/font_color = Color(1, 0.92, 0.73, 1)',
                 'theme_override_colors/font_outline_color = Color(0.13, 0.15, 0.18, 1)',
                 'theme_override_constants/outline_size = 3',
                 f'text = "{label}"', 'horizontal_alignment = 1','vertical_alignment = 1','']
    (PARTS/"hotel_street_district.tscn").write_text("\n".join(ext+node))


def paving_cells():
    tiles = []
    for y in range(5,12):
        for x in range(60):
            palette = {5:0,6:0,7:4,8:0,9:8,10:12,11:16}[y]
            # Tree grates are centered on the authored footprints on an independent overlay below.
            tiles.append((x,y,0,palette + (x*7+y*3)%4,0,0))
    return b64encode(b"\0\0"+b"".join(pack("<hhhhhh",*tile) for tile in tiles)).decode()


def paving():
    art = ROOT / "assets/art/tilesets"
    img = Image.new("RGBA",(32*20,32),"#283546")
    for atlas_x in range(20):
        style,v=divmod(atlas_x,4)
        t=Image.new("RGBA",(32,32))
        d=ImageDraw.Draw(t)
        material=[["343f51","3c485c","455367","687486"],
                  ["3b485a","43516a","576678","827b63"],
                  ["2d4753","34555d","3e6469","8a9a89"],
                  ["28374a","2f3e50","3c4b5c","718492"],
                  ["283648","2f3b4d","3c495a","a3987f"]][style]
        d.rectangle((0,0,31,31),fill="#"+material[1])
        for j in range(33):
            x,y=rng.randrange(32),rng.randrange(32)
            d.line((x,y,x+rng.randrange(1,6),y),fill="#"+rng.choice(material[:3]))
        if style==0 or style==1:
            for yy in [0,16,31]:
                d.line((0,yy,31,yy),fill="#"+material[0])
                if yy!=31:
                    d.line((0,yy+1,31,yy+1),fill="#"+material[2])
            for x,y in [(0,0),(16,16)]:
                d.line((x,y,x,y+15),fill="#"+material[0])
        if style==1:
            # A continuous narrow amber tactile seam and shallow channel at the sidewalk edge.
            d.rectangle((0,26,32,30),fill="#"+material[3])
            for x in range(1,32,4):
                d.line((x,27,x+1,28),fill="#aba086")
        if style==2:
            d.rectangle((0,0,31,2),fill="#627679")
            d.rectangle((0,30,31,31),fill="#29404a")
            if v in (0,2):
                d.line((4,5,27,5),fill="#829592")
        if style==3:
            d.rectangle((0,0,31,2),fill="#71808c")
            d.line((0,3,31,3),fill="#48596a")
            if v==0:
                d.line((3,29,28,29),fill="#9e9a82")
        if style==4 and v in (0,2):
            d.line((8,10,31,10),fill="#727884")
        for j in range(2):
            x,y=rng.randrange(30),rng.randrange(6,30)
            if style<4:
                d.line((x,y,x+rng.randrange(1,8),y),fill=rng.choice(["#77858e","#808997","#697f8a","#8f887d"]))
        img.paste(t,(atlas_x*32,0))
    img.save(art/"hotel_street_paving.png",optimize=True)
    r=['[gd_resource type="TileSet" format=3]','',
       '[ext_resource type="Texture2D" path="res://assets/art/tilesets/hotel_street_paving.png" id="Wet"]','',
       '[sub_resource type="TileSetAtlasSource" id="Atlas"]',
       'texture = ExtResource("Wet")','texture_region_size = Vector2i(32,32)']
    r.extend(f'{x}:0/0 = 0' for x in range(20))
    r+=['','[resource]','tile_size = Vector2i(32,32)','sources/0 = SubResource("Atlas")','']
    (ROOT/"assets/tilesets/hotel_street.tres").write_text("\n".join(r))


def marks():
    img=Image.new("RGBA",(1920,168))
    d=ImageDraw.Draw(img)
    for x,y in TREES:
        y-=192
        d.ellipse((x-38,y-7,x+27,y+13),fill=(16,24,40,74))
        d.rectangle((x-19,y-9,x+19,y+9),fill="#556371",outline="#76848c")
        for j in range(-16,19,4):
            d.line((x+j,y-6,x+j,y+5),fill="#303b4b")
        d.ellipse((x-9,y-6,x+9,y+7),fill="#383e4c")
    for i,x in enumerate([228,322,416,720,880,1040,1200,1360,1520,1680,1840]):
        # Broken colored light bars only under shop glazing, not across the whole atlas.
        for j in range(34):
            dy=rng.randint(4,133)
            t=1-dy/141
            width=round(rng.randint(11,62)*t)
            u=x+rng.randint(-29,29)
            c=(163,197,188) if x==1680 else (221,172,110)
            d.line((u-width,dy,u+width,dy),fill=(*c,round((17+rng.randint(7,59))*t)),width=1+j%4//2)
    for x in [456,515,1595,1651]:
        d.line((x-22,124,x+22,124),fill="#8a9da2")
        d.line((x-22,95,x+22,95),fill="#87949b")
        d.line((x-22,95,x-22,103),fill="#87949b")
        d.line((x-22,117,x-22,124),fill="#87949b")
    for x in [103,590,760,930,1140,1355,1760]:
        y=109
        ink="#829f9e"
        for w in [-10,10]:
            d.ellipse((x+w-5,y-5,x+w+5,y+5),outline=ink)
        d.line((x-10,y,x-2,y-7,x+10,y,x-10,y),fill=ink)
        d.line((x-5,y-8,x+1,y-8),fill=ink)
        d.line((x+10,y,x+6,y-10,x+11,y-10),fill=ink)
    img.save(ROOT/"assets/art/tilesets/hotel_street_details.png",optimize=True)


hotel()
row_shop("NoodleHouse",0,"796f66","62534e","a8987d","8a564a","c5a579")
row_shop("FlowerShop",1,"666f70","565f63","9a9d8b","49665d","95a580")
row_shop("BookShop",2,"876b5e","69564e","a4947d","696178","c4a37b")
row_shop("TeaHouse",0,"6b7778","53626a","9c9c8d","526569","b3a17d")
row_shop("CornerBakery",3,"7f7163","695c58","b19d88","64495c","d6ac78")
row_shop("Pharmacy",2,"677680","536371","9da89a","51697d","b6c2b6")
lane_gate()
seven()
for i in range(3): tree(i)
paving()
marks()
court()
