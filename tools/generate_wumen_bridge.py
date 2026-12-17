#!/usr/bin/env python3
"""Explicit offline scene/atlas authoring. Generated .tscn is editor source of truth.

Run with --write FROM the repo only to regenerate intentionally. Preserves the
user-delivered model. Draws original 32 px art; never recreates layout at runtime.
"""
import argparse
import base64
import math
import random
import struct
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
INK, WATER = "#343c44", "#284f57"
C = 32
rng = random.Random(103)
parts = []
tile_names = [
    "Silt water", "Wide water", "Wind ripple", "Quay shade",
    "Light granite", "Warm granite", "Worn granite", "Waterline granite",
    "Reed grass", "Footworn gravel", "Shade gravel", "Dark reed grass",
    "Channel foam W", "Channel foam E", "Quay cap W", "Quay cap E",
]

def atlas():
    im = Image.new("RGBA", (128, 128))
    for i in range(16):
        base = [WATER, "#294f58", WATER, "#284e55", "#968c7a", "#968b78",
                "#9b917e", "#625d57", "#596956", "#888274", "#77756b", "#475b50",
                WATER, WATER, "#827a69", "#827a69"][i]
        ti = Image.new("RGBA", (32, 32), base)
        d = ImageDraw.Draw(ti)
        if i < 4 or 12 <= i < 14:
            for _ in range(14):
                x,y = rng.randrange(31),rng.randrange(32)
                l = rng.randrange(2,10)
                d.line((x,y,min(31,x+l),y),rng.choice(["#375f64", "#2e575e", "#2b5159", "#325960", base]))
            if i in (12,13):
                for y in [2,6,11,17,21,29]:
                    x = rng.randrange(0,6) if i==12 else rng.randrange(26,32)
                    d.line((x,y,min(31,x+3),y),"#53736e")
        elif i in (4,5,6,7,14,15):
            for y in [7,15,23,31]:
                d.line((0,y,31,y), "#6a645c" if i!=7 else "#494c4e")
                d.line((0,(y+1)%32,31,(y+1)%32), "#b3a38d" if i!=7 else "#827b70")
                x = 12 if y%16==7 else 23
                d.line((x,y-6,x,y-1),"#72695e" if i!=7 else "#4b4a4a")
            for _ in range(33):
                x,y = rng.randrange(32),rng.randrange(32)
                if y%8 not in (0,7):
                    d.point((x,y),rng.choice(["#81776b","#a29885",base]))
            if i in (14,15):
                x = 31 if i==14 else 0
                d.line((x,0,x,31),"#aaa08b")
        else:
            for _ in range(56):
                x,y = rng.randrange(32), rng.randrange(32)
                d.line((x,y,min(31,x+rng.randrange(3)),y),rng.choice(
                    ["#5f6e56","#778061","#46574e","#859169",base] if i in (8,11) else
                    ["#706d65","#a0937d","#99907f","#7c786c",base]))
        im.paste(ti, (32*(i%4),32*(i//4)))
    im.save(ROOT/"assets/art/tilesets/wumen_moat.png")
    res = ['[gd_resource type="TileSet" format=3]', "",
           '[ext_resource type="Texture2D" path="res://assets/art/tilesets/wumen_moat.png" id="Atlas"]','',
           '[sub_resource type="TileSetAtlasSource" id="Map"]','texture = ExtResource("Atlas")',
           'texture_region_size = Vector2i(32, 32)']
    res += [f"{i%4}:{i//4}/0 = 0" for i in range(16)]
    res += ["","[resource]","tile_size = Vector2i(32, 32)","sources/0 = SubResource(\"Map\")",""]
    (ROOT/"assets/tilesets/wumen_moat.tres").write_text("\n".join(res))

def props():
    # Whole, individually placeable Panmen wall, gatehouse silhouette, willow and sampan.
    p=Image.new("RGBA",(544,288))
    d=ImageDraw.Draw(p)
    # Wall module at (0,0): dressed granite plinth, soft grey brick, crenellation.
    for x in range(0,128,16):
        d.rectangle((x,4,x+9,15),fill="#666870")
        d.line((x,4,x+9,4),fill="#909189")
    d.rectangle((0,13,127,61),fill="#767777")
    for row,y in enumerate(range(16,56,5)):
        for x in range(-10 if row%2 else 0,128,12):
            d.rectangle((max(0,x),y,min(127,x+10),y+3),fill=rng.choice(
                ["#7c7f7d","#737675","#686e70","#898785","#797871"]))
    d.rectangle((0,56,127,61),fill="#535758")
    d.line((0,55,127,55),fill="#969189")
    # Gatehouse at (128,0); wall and water-gate theme are historically inspired.
    ox=128
    d.polygon([(ox+5,111),(ox+132,111),(ox+154,132),(ox+154,173),(ox,173),(ox,136)],fill="#777677")
    for y in range(119,172,6):
        for x in range(0,153,11):
            d.line((ox+x,y,ox+min(x+8,149),y),fill=rng.choice(["#6b6c6c","#545b61","#868481","#7b7771"]))
    d.rectangle((ox+35,81,ox+119,131),fill="#73483d")
    for x in (38,65,89,115):
        d.rectangle((ox+x,82,ox+x+3,136),fill="#a56549")
        d.line((ox+x,83,ox+x,135),fill="#c38156")
    d.rectangle((ox+44,95,ox+113,119),fill="#463d3d")
    for x in range(48,113,7):
        d.line((ox+x,95,ox+x,117),fill="#8b5f49")
    def roof(x0,x1,peak,edge):
        xmid=(x0+x1)//2
        verts=[(x0,edge-8),(x0+17,edge-5),(xmid-30,peak+2),(xmid+30,peak+2),
               (x1-17,edge-5),(x1,edge-8),(x1-1,edge+5),(xmid,edge+12),(x0+1,edge+5)]
        d.polygon([(ox+x,y) for x,y in verts],fill="#334650",outline="#24363e")
        d.line((ox+xmid-30,peak+1,ox+xmid+30,peak+1),fill="#61717a",width=2)
        for x in range(x0+15,x1-9,4):
            top=int(peak+max(0,abs(x-xmid)-27)*.9+3)
            if top<edge:
                d.line((ox+x,top,ox+int(xmid+(x-xmid)*1.13),edge+7),fill=rng.choice(
                    ["#4d6168","#3c525a","#5c6871","#263a43"]))
        d.line((ox+x0+2,edge+4,ox+xmid,edge+11,ox+x1-1,edge+4),fill="#6e7b7c",width=2)
    roof(9,146,57,81)
    d.rectangle((ox+49,43,ox+109,77),fill="#784e3e")
    for x in range(53,108,10):
        d.line((ox+x,47,ox+x,69),fill="#b78b65",width=2)
    roof(25,130,18,48)
    for x in (26,118):
        d.rectangle((ox+x,112,ox+x+7,121),fill="#b76242")
        d.rectangle((ox+x+2,113,ox+x+5,119),fill="#f0ad64")
    d.ellipse((ox+58,140,ox+99,179), fill="#474c50",outline="#a39a83",width=3)
    d.rectangle((ox+60,160,ox+97,173),fill="#474c50")
    d.rectangle((ox+67,159,ox+90,173),fill="#323b43")
    # Painted willow, not the old 3D tree. Weighted pendant branches.
    ox=288
    d.polygon([(ox+50,124),(ox+56,99),(ox+61,60),(ox+72,42),(ox+66,74),
               (ox+68,102),(ox+79,127)],fill="#504946")
    d.line((ox+63,120,ox+62,89,ox+68,54), fill="#716452",width=4)
    crown=[(16,44,24,18),(33,27,31,22),(56,20,34,15),(77,29,33,21),
           (98,42,25,14),(55,43,40,24),(75,53,29,15)]
    for x,y,w,h in crown:
        d.ellipse((ox+x-w//2,y-h//2,ox+x+w//2,y+h//2), fill="#394f46")
    for _ in range(675):
        cy=rng.randrange(len(crown))
        x,y,w,h=crown[cy]
        dx=rng.randrange(-w//2,w//2)
        dy=rng.randrange(-h//2,h//2)
        if (2*dx/w)**2+(2*dy/h)**2<=1:
            color=rng.choice(["#43634c","#547354","#678258","#778d63","#334e43"])
            k=0 if rng.random()<.25 else rng.randrange(2,5)
            d.line((ox+x+dx,y+dy,ox+x+dx+k,y+dy), fill=color)
    for i in range(72):
        x=rng.randrange(12,111)
        y=37+int(abs(x-56)*.26)+rng.randrange(-8,12)
        length=rng.randrange(16,59)
        lean=rng.randrange(-8,9)
        d.line((ox+x,y,ox+x+lean//2,y+length//2,ox+x+lean,y+length),
               fill=rng.choice(["#547151","#566c4b","#627a4d","#405c48"]))
    # Low roofed boat in the moat backdrop, pixel scale reserved for world props.
    ox=416
    d.polygon([(ox+5,36),(ox+72,35),(ox+93,31),(ox+80,48),(ox+22,52)],fill="#493e3a",outline="#242e37")
    d.line((ox+15,38,ox+80,37),fill="#b08b62",width=2)
    d.polygon([(ox+24,34),(ox+31,19),(ox+37,17),(ox+63,17),(ox+69,22),(ox+72,34)],
              fill="#71635a",outline="#413f43")
    for y in range(20,33,3):
        d.line((ox+29,y,ox+68,y),fill="#9b8268")
    # Small whitewashed storehouses of the old city, divided from the historic gate.
    # Hand-placed roof ridges, lattice work, stone footings. Two distinct masses.
    for x,y,w,h,flip in [(0,194,138,84,False),(160,181,179,101,True)]:
        e=x+w-1
        d.polygon([(x+7,y+33),(e-7,y+23),(e-7,y+h-2),(x+7,y+h-2)],
                  fill="#c4b8a0",outline="#615f58")
        d.polygon([(e-36,y+32),(e-7,y+23),(e-7,y+h-2),(e-36,y+h-2)],
                  fill="#a79d8b")
        d.rectangle((x+8,y+h-14,e-7,y+h-3),fill="#737a74")
        for rx in range(x+10,e-7,13):
            d.line((rx,y+h-7,min(e-7,rx+10),y+h-7),fill="#9d9b8c")
        d.polygon([(x+4,y+35),(x+17,y+22),(x+27,y+9),(e-11,y+6),(e-5,y+20),
                   (e,y+33),(e-40,y+41),(x+19,y+43)], fill="#36454b",outline="#2b383f")
        d.line((x+27,y+9,e-11,y+6), fill="#6b7475",width=2)
        for rx in range(x+27,e-10,4):
            d.line((rx,y+11,rx-15,y+40),fill=rng.choice(["#4f6063","#5c6e70","#415657"]))
        d.line((x+3,y+35,x+15,y+40,e-40,y+41,e-2,y+34), fill="#718283")
        for rx in (x+27,x+86):
            d.rectangle((rx,y+50,rx+18,y+63),fill="#625446",outline="#544e48")
            d.rectangle((rx+2,y+53,rx+16,y+61),fill="#b88e61")
            for b in (4,9,14):
                d.line((rx+b,y+53,rx+b,y+61),fill="#715c49")
        dx=x+(w//2 if flip else 54)
        d.rectangle((dx,y+h-36,dx+22,y+h-7), fill="#514a41")
        d.rectangle((dx+3,y+h-32,dx+19,y+h-7), fill="#7c6754")
        for tx in [dx+7,dx+14]:
            d.line((tx,y+h-31,tx,y+h-8),fill="#50483d")
        d.line((dx-2,y+h-6,dx+24,y+h-6),fill="#a39685",width=2)
    # Dark timber landing, rail joints and posts tuned to the player.
    ox=350
    d.polygon([(ox,223),(ox+110,223),(ox+110,261),(ox,270)],
              fill="#746250",outline="#463e3b")
    for x in range(ox+1,ox+110,6):
        d.line((x,225,x,268-int((x-ox)*.07)),fill=rng.choice(["#574c41","#a38a68","#71624d"]))
    d.line((ox,269,ox+109,260),fill="#493e35",width=3)
    for x in (ox+6,ox+51,ox+104):
        d.rectangle((x,232,x+4,243),fill="#6d5343",outline="#493d34")
        d.line((x+1,233,x+3,233),fill="#b58e5d")
    # Low individual plant clusters.
    for i,(cx,cy) in enumerate([(492,216),(520,217),(496,245),(519,270)]):
        for j in range(100):
            dx=rng.randrange(-14,15); dy=rng.randrange(-12,7)
            if dx*dx+(dy*1.1)**2<166:
                d.line((cx+dx,cy+dy,cx+dx+2,cy+dy-1),
                       fill=rng.choice(["#415346","#526957","#627960","#738963","#839464"]))
    p.save(ROOT/"assets/art/props/panmen/wumen_moat_props.png")

def add(*lines):
    parts.extend([*lines,""])

def node(name, type_, parent=".", *args):
    add(f'[node name="{name}" type="{type_}" parent="{parent}"]', *args)

def tiles(name, cells):
    data=b"\0\0"+b"".join(struct.pack("<6h",x,y,0,i%4,i//4,0) for x,y,i in cells)
    node(name,"TileMapLayer","Environment", f'tile_map_data = PackedByteArray("{base64.b64encode(data).decode()}")',
         'tile_set = ExtResource("Tiles")')

def prop(name,x,y,rect, parent="Environment", depth=0):
    node(name, "Sprite2D", parent, f'position = Vector2({x}, {y})', f'z_index = {depth}',
         'centered = false', 'texture = ExtResource("Props")',
         'region_enabled = true',f'region_rect = Rect2{rect}')

def rect_box(name,x0,y0,x1,y1):
    node(name,"StaticBody2D","Collisions", f'position = Vector2({(x0+x1)/2}, {(y0+y1)/2})')
    node("Shape","CollisionShape2D","Collisions/"+name,
         f'scale = Vector2({(x1-x0)/2}, {(y1-y0)/2})','shape = SubResource("Box")')

def scene():
    add('[gd_scene format=3]',
        '[ext_resource type="TileSet" path="res://assets/tilesets/wumen_moat.tres" id="Tiles"]',
        '[ext_resource type="Texture2D" path="res://assets/art/props/panmen/wumen_moat_props.png" id="Props"]',
        '[ext_resource type="PackedScene" path="res://assets/art/props/panmen/wumen_bridge.glb" id="Wumen"]',
        '[ext_resource type="Texture2D" path="res://assets/art/characters/story/lin_tao.png" id="Tao"]',
        '[ext_resource type="PackedScene" path="res://scenes/shared/interaction_bubble.tscn" id="Bubble"]',
        '[ext_resource type="Script" path="res://scripts/characters/depth_traveller.gd" id="Depth"]')
    add('[sub_resource type="RectangleShape2D" id="Box"]','size = Vector2(2, 2)')
    add('[sub_resource type="Environment" id="BridgeLighting"]','ambient_light_source = 2',
        'ambient_light_color = Color(0.88, 0.93, 1, 1)','ambient_light_energy = 0.71',
        'reflected_light_source = 2', 'background_mode = 0')
    add('[node name="WumenBridge" type="Node2D"]','texture_filter = 1',
        'metadata/world_width = 1248','metadata/world_height = 608',
        'metadata/native_click_navigation = true',
        'metadata/native_chunks = PackedStringArray("wumen_moat", "panmen_landing", "airport_floor")')
    node("Environment","Node2D",".","z_index = -4")
    cells=[]
    for y in range(19):
        inset=[0,0,0,0,1,1,1,0,0,0,1,1,0,0,0,0,0,1,1][y]
        left=20+inset
        right=25+inset
        for x in range(39):
            # Shallow inlet turns alongside the mooring, as a side reach of the moat.
            inlet = 17 if x<6 or x>13 else 16
            if (x<left and y==inlet) or x in (left,right):
                i = 7 if x<=left else 15
            elif (x<left and y>inlet) or (left < x < right):
                i = rng.choice([0,0,0,1,1,2,3,3])
            else:
                main = (12<=y<=15 and x<left) or (10<=y<=14 and x>right)
                upper_trail = (x<left-1 and 5<=x<=18 and y==3+abs(x-14)//4)
                i = rng.choice([4,4,5,6]) if main else 9 if upper_trail else 8 if x<left else 11
            cells.append((x,y,i))
    tiles("GroundAndMoat",cells)
    # Contrast between ochre quay wall and the gate's shaded brick. Anchor on the north (screen-right) bank.
    for x in (832,960,1088,1216):
        prop(f"CityWall{x}",x,264,(0,0,128,64))
    prop("WaterAndLandGate",895,151,(128,0,160,176),depth=1)
    # Raised approach ledges and rest areas are separate authored assets.
    prop("LandingStore",5,284,(0,192,144,96))
    prop("QuayWarehouse",229,268,(160,176,180,112))
    prop("BackRowEaves",517,105,(160,176,180,112))
    prop("GardenStoreEaves",424,79,(0,192,144,96))
    prop("MooringDeck",59,501,(350,218,111,54))
    for x,y in [(12,309),(154,297),(367,305),(427,184),(547,215),(852,164),(1121,302)]:
        prop(f"Willow{x}",x,y,(288,0,124,128),depth=0)
    for x,y in [(35,401),(194,381),(250,416),(312,396),(404,409),(945,344),
                (1011,362),(1091,355),(1177,368),(21,489),(314,502),(393,511),(417,269),
                (471,233),(514,265),(548,297),(574,264),(618,224),(599,292),(907,205),
                (847,302),(586,164),(558,186)]:
        prop(f"BankPlants{x}",x,y,(475,198,33,30))
    prop("MooredSampan",58,529,(416,0,96,58))
    prop("MoatBarge",685,485,(416,0,96,58))
    prop("UpperBoat",687,225,(416,0,96,58))
    # Bridge model is editable. Orthographic projection: x pixels = 720 + .55*12*x;
    # y pixels = 440 + sin(42°)*12*1.15*z - cos(42°)*12*.90*y.
    node("BridgeView","SubViewportContainer","Environment",
         "offset_left = 440.0","offset_top = 251.0","offset_right = 1000.0","offset_bottom = 491.0","mouse_filter = 2","z_index = 1")
    node("Render","SubViewport","Environment/BridgeView","disable_3d = false",
         "transparent_bg = true","handle_input_locally = false","own_world_3d = true",
         "size = Vector2i(560, 240)","render_target_update_mode = 4","canvas_item_default_texture_filter = 0")
    path="Environment/BridgeView/Render"
    node("World","Node3D",path)
    path+="/World"
    node("Light","DirectionalLight3D",path,'rotation_degrees = Vector3(-61, -37, 0)',
         'light_color = Color(1, 0.92, 0.77, 1)','light_energy = 0.87')
    node("Camera","Camera3D",path,
         f'position = Vector3(0, {math.sin(math.radians(42))*34:.5f}, {-69/(12*math.sin(math.radians(42)))+math.cos(math.radians(42))*34:.5f})',
         'rotation_degrees = Vector3(-42, 0, 0)', 'projection = 1','size = 20.0',
         'current = true','environment = SubResource("BridgeLighting")')
    add(f'[node name="WumenGraniteStairs" parent="{path}" instance=ExtResource("Wumen")]',
        'scale = Vector3(0.55, 0.9, 1.15)')
    node("DepthTraveller","Node2D",".","z_index = -1",'script = ExtResource("Depth")')
    node("NPCs","Node2D")
    node("LinTao","Node2D","NPCs","position = Vector2(736, 350)","z_index = -1")
    node("Sprite","Sprite2D","NPCs/LinTao","position = Vector2(0, -30)",
         "texture = ExtResource(\"Tao\")","scale = Vector2(0.3125, 0.3125)",
         "region_enabled = true","region_rect = Rect2(128, 0, 128, 192)")
    add('[node name="StoryPrompt" parent="NPCs/LinTao" instance=ExtResource("Bubble")]',
        'position = Vector2(0, -60)','kind = "orange"',
        'story_stage = "wumen_bridge"','interaction_offset = Vector2(-28, 60)')
    node("Objectives","Node2D")
    node("wumen_bridge","Marker2D","Objectives","position = Vector2(708, 350)")
    node("SpawnPoints","Node2D")
    node("wumen_bridge","Marker2D","SpawnPoints","position = Vector2(145, 485)")
    node("Collisions","Node2D")
    # Shores and retaining high ground constrain the two plazas.
    rect_box("LeftRaisedSlope",0,0,495,419)
    rect_box("RightCityWall",944,0,1248,383)
    rect_box("NorthWater",495,0,944,297)
    # Contiguous narrow bridge walk channel. Blockers stitched from native
    # rectangles follow the rise of the imported central tread geometry.
    def deck_y(x):
        m=abs((x-720)/(12*.55))
        h=max(2.30,11.25-max(0.0,m-1)*.278)
        return 440-math.cos(math.radians(42))*12*.9*h
    for i,x in enumerate(range(496,945,16)):
        y=deck_y(x+8)
        rect_box(f"UpperParapet{i:02}",x,296,x+16,round(y-20))
        rect_box(f"LowerParapet{i:02}",x,round(y+20),x+16,608)
    rect_box("WestBankWaterline",0,516,495,608)
    rect_box("WestTowpathEdge",455,475,495,608)
    rect_box("SouthCanalEdge",944,478,1248,608)
    (ROOT/"scenes/chapter_03_suzhou/day_suzhou_wumen.tscn").write_text("\n".join(parts))

if __name__=="__main__":
    args=argparse.ArgumentParser(description=__doc__)
    args.add_argument("--write",action="store_true",required=True)
    args.parse_args()
    atlas()
    props()
    scene()
