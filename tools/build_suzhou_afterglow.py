"""Offline Godot scene recipe. From repo root: python tools/build_suzhou_afterglow.py --write.
Run only when deliberately re-authoring these two locations. The .tscn is the
live, editable layout; the game does not execute this tool or load a recipe."""
import argparse
import base64
import random
import struct
from pathlib import Path

import build_afterglow_art as art

ROOT=Path(__file__).resolve().parents[1]
R=random.Random(441)
QUAY="scenes/chapter_03_suzhou/day_suzhou_panmen_lane.tscn"
YARD="scenes/shared/road_stops/suzhou_moped_shop.tscn"
KIT="assets/tilesets/suzhou_afterglow.tres"
WUMEN={
    "Willow":(448,0,192,176),"House":(0,0,224,192),"TeaRoom":(224,0,224,192),
    "Bush":(0,624,112,48),"Blossoms":(112,624,112,48),"Autumn":(224,624,112,48),
    "Grove":(448,480,224,144),"Skyline":(112,1024,512,96),"Pagoda":(0,1024,100,150),
    "Reeds":(112,784,80,48),"Boat":(0,384,192,80),"Pot":(976,1120,64,96),
    "Lamp":(832,0,64,104),"Dapple":(672,624,224,64),
    "Ripples":(576,1248,320,148)}
MUTED="Color(0.69, 0.69, 0.88, 1)"
BLUE="Color(0.49, 0.53, 0.77, 1)"


def write_kit():
    rows=['[gd_resource type="TileSet" format=3]', '',
        '[ext_resource type="Texture2D" path="res://assets/art/tilesets/suzhou_afterglow.png" id="Atlas"]','',
        '[sub_resource type="TileSetAtlasSource" id="Tiles"]','texture = ExtResource("Atlas")',
        'texture_region_size = Vector2i(32, 32)']
    rows.extend(f"{i%8}:{i//8}/0 = 0" for i in range(48))
    rows.extend(["","[resource]","tile_size = Vector2i(32, 32)",'sources/0 = SubResource("Tiles")',""])
    (ROOT/KIT).write_text("\n".join(rows))


class Room:
    def __init__(self,name,cols,rows,assets,yard=False):
        self.assets=assets
        self.cols,self.rows=cols,rows
        self.out=['[gd_scene format=3]', '',
            f'[ext_resource type="TileSet" path="res://{KIT}" id="TileSet"]',
            '[ext_resource type="Texture2D" path="res://assets/art/props/panmen/wumen_moat_props.png" id="Wumen"]',
            '[ext_resource type="Texture2D" path="res://assets/art/props/panmen/afterglow.png" id="Art"]',
            '[ext_resource type="Texture2D" path="res://assets/art/characters/crowds/residents.png" id="Residents"]',
            '[ext_resource type="PackedScene" path="res://scenes/shared/interaction_bubble.tscn" id="Bubble"]']
        if yard:
            self.out.extend(['[ext_resource type="Texture2D" path="res://assets/art/vehicles/electric_moped.png" id="Moped"]',
                    '[ext_resource type="Script" path="res://scripts/chapter_03_suzhou/repair_yard.gd" id="Daybreak"]'])
        self.out.extend(['','[sub_resource type="RectangleShape2D" id="Unit"]','size = Vector2(2, 2)', '',
            f'[node name="{name}" type="Node2D"]','texture_filter = 1',
            f'metadata/world_width = {32*cols}',f'metadata/world_height = {32*rows}',
            'metadata/native_click_navigation = true',
            'metadata/native_chunks = PackedStringArray("airport_floor", "shanghai_native", "panmen_evening")'])
        if yard:
            self.out.append('script = ExtResource("Daybreak")')
        self.node("Environment","Node2D",".","z_index = -4")
        for section in ("NPCs","Objectives","SpawnPoints","Exits","Collisions"):
            self.node(section,"Node2D",".")
        self.node("Horizon","Node2D","Environment")
        if yard:
            self.node("Dawn","Node2D","Environment/Horizon")
            self.node("Dusk","Node2D","Environment/Horizon")
        for x in range(0,cols*32,640):
            if yard:
                self.prop(f"Morning{x}","Daybreak",x,0,"Environment/Horizon/Dawn")
            self.prop(f"Sky{x}","Evening",x,0,"Environment/Horizon/Dusk" if yard else "Environment/Horizon")
        self.node("Town","Node2D","Environment")
        if yard:
            self.out.append("modulate = Color(0.83, 0.79, 0.97, 1)")
        for x in range(0,cols*32,512):
            self.prop(f"Rooftops{x}","Skyline",x,51,"Environment/Town",BLUE)
        self.prop("Ruiguang","Pagoda",277 if yard else 688,16,"Environment/Town",MUTED)

    def node(self,name,kind,parent,*props):
        self.out.extend(['',f'[node name="{name}" type="{kind}" parent="{parent}"]',*props])

    def prop(self,name,asset,x,y,parent="Environment/Town",tint=None):
        if asset=="Moped":
            sheet,rect="Moped",(192,0,64,72)
        elif asset in WUMEN:
            sheet,rect="Wumen",WUMEN[asset]
        else:
            sheet,rect="Art",self.assets[asset]
        self.node(name,"Sprite2D",parent,f"position = Vector2({x}, {y})",'centered = false',
            f'texture = ExtResource("{sheet}")','region_enabled = true',f'region_rect = Rect2{rect}')
        if tint:
            self.out.append("modulate = "+tint)

    def tiles(self,name,cells):
        payload=b"\0\0"+b"".join(struct.pack("<6h",x,y,0,i%8,i//8,0) for (x,y),i in sorted(cells.items()))
        self.node(name,"TileMapLayer","Environment/Town",
            f'tile_map_data = PackedByteArray("{base64.b64encode(payload).decode()}")',
            'tile_set = ExtResource("TileSet")')

    def block(self,name,x,y,right,bottom):
        self.node(name,"StaticBody2D","Collisions",f"position = Vector2({(x+right)/2}, {(y+bottom)/2})")
        self.node("Shape","CollisionShape2D","Collisions/"+name,f"scale = Vector2({(right-x)/2}, {(bottom-y)/2})",
                  'shape = SubResource("Unit")')

    def actor(self,name,identifier,stage,x,y,row,direction,offset):
        self.node(name,"Node2D","NPCs",f"position = Vector2({x}, {y})",f'metadata/dialogue_id = "suzhou.story.{identifier}"')
        self.node("Sprite","Sprite2D","NPCs/"+name,"position = Vector2(0, -30)","scale = Vector2(0.625, 0.625)",
                  'texture = ExtResource("Residents")','region_enabled = true',
                  f'region_rect = Rect2({64*direction}, {96*row}, 64, 96)','region_filter_clip_enabled = true')
        self.out.extend(["",f'[node name="InteractionBubble" parent="NPCs/{name}" instance=ExtResource("Bubble")]',
                 'position = Vector2(0, -65)','kind = "orange"',f'story_stage = "{stage}"',
                 f'interaction_offset = Vector2({offset[0]}, {65+offset[1]})'])

    def marker(self,key,group,x,y):
        self.node(key,"Marker2D",group,f"position = Vector2({x}, {y})")

    def write(self,file):
        (ROOT/file).write_text("\n".join(self.out)+"\n")


def railing(cells,x0,x1,y):
    for x in range(x0,x1):
        cells[x,y]=28 if x==x0 else 30 if x==x1-1 else 29 if (x-x0)%3 else 28


def quay(assets):
    r=Room("PanmenLanternQuay",38,17,assets)
    # Three stairs, two lower towpaths. The water cuts into the middle so
    # a straight-line dash from the boat to the yard can't cross the moat.
    ground,steps,edge,rails={},{},{},{}
    for x in range(r.cols):
        end=10 if 11<=x<18 or x>=32 else 13
        for y in range(4,r.rows):
            if y<7:
                tile=R.randrange(24,28)
            elif y<end:
                tile=R.randrange(4)
            elif y==end:
                tile=23 if x%4==0 else 24
            else:
                tile=R.randrange(12,16) if x in (5,6,12,18,19,33,34) else R.randrange(8,12)
            ground[x,y]=tile
    for x0,x1 in [(0,7),(22,28)]:
        for x in range(x0,x1):
            for y in range(6,10):
                edge[x,y]=R.randrange(24,28) if y>6 else 36
    for x0 in (7,18,28):
        for x in range(4):
            for y in (9,10):
                steps[x0+x,y]=16+x
    for x0,x1,y in [(0,11,12),(11,18,9),(18,32,12),(32,38,9)]:
        railing(rails,x0,x1,y)
    r.tiles("CanalAndFlagstones",ground)
    r.tiles("RetainingWalls",edge)
    r.tiles("StoneStairs",steps)
    r.tiles("QuayRails",rails)
    r.prop("Teahouse","TeaRoom",-12,122,tint=MUTED)
    r.prop("TeaGarden","Grove",123,83,tint=BLUE)
    r.prop("WestWillow","Willow",-82,148,tint=MUTED)
    r.prop("NorthLight","Lamp",224,125)
    r.prop("House","House",536,36,tint=MUTED)
    r.prop("EastGrove","Grove",753,100,tint=MUTED)
    r.prop("QuayScreen","Grove",858,80,tint=BLUE)
    r.prop("MorningHouse","House",1036,36,tint=MUTED)
    r.prop("CounterLight","Light",390,213)
    r.prop("Counter","QuayOffice",327,84)
    r.prop("NewspapermanPot","Pot",284,133)
    r.prop("WillowShadow","Dapple",685,305)
    r.prop("Willow","Willow",701,149,tint=MUTED)
    r.prop("GateLight","Light",1012,223)
    r.prop("WheelGate","WorkshopGate",976,88)
    for i,(x,y,asset) in enumerate([(30,282,"Autumn"),(137,278,"Blossoms"),(540,186,"Bush"),(706,283,"Bush"),
                                    (797,282,"Autumn"),(878,187,"Blossoms"),(1127,187,"Bush")]):
        r.prop(f"Shrub{i}",asset,x,y,tint=MUTED)
    r.prop("Mooring","Boat",30,407,tint=MUTED)
    r.prop("MoatReeds","Reeds",238,420,tint=MUTED)
    r.prop("WetRocks","Reeds",609,424,tint=BLUE)
    r.prop("EasternSedges","Reeds",1051,335,tint=MUTED)
    r.prop("DoorReflections","Ripples",960,366,tint=MUTED)
    r.actor("Boatman","mooring_boatman","panmen_help",199,350,14,1,(-35,14))
    r.actor("Chen","moat_office","panmen_office",471,244,10,0,(-39,26))
    r.marker("panmen_help","SpawnPoints",64,361)
    for k,x,y in [("panmen_help",164,364),("panmen_office",432,270),("panmen_yard_gate",1088,257)]:
        r.marker(k,"Objectives",x,y)
    r.block("Town",0,0,1216,228)
    r.block("TeaRoom",0,220,222,321)
    r.block("StepsByBoat",222,220,252,240)
    r.block("PottedShrub",290,220,339,241)
    r.block("WillowBed",704,220,895,322)
    r.block("LowerMoat",0,402,1216,544)
    r.block("QuayInlet",352,306,575,410)
    r.block("MoatAtGate",1024,306,1216,410)
    r.write(QUAY)


def yard(assets):
    r=Room("suzhou_moped_shop",30,13,assets,True)
    ground={}
    for x in range(r.cols):
        for y in range(4,r.rows):
            if y<7:
                tile=R.randrange(24,28)
            elif y==7 or y==10:
                tile=R.choice([44,45])
            elif y>10:
                tile=R.choice([24,25,26,27])
            else:
                tile=R.choice([4,5,6,7])
            ground[x,y]=tile
    r.tiles("WorkshopCourt",ground)
    r.tiles("Drain", {(x,10):46 for x in range(0,30)})
    r.tiles("LoadingApron",{(x,y):R.randrange(4) for x in range(16,28) for y in range(7,10)})
    yardwall={}
    for x in range(6,15):
        for y in (4,5,6):
            yardwall[x,y]=33 if x==6 else 34 if x==14 else 35 if y==6 else 32
    r.tiles("PlasterReturn",yardwall)
    r.tiles("SparePartsShutter",{(x,y):40 if x==9 else 42 if x==12 else 43 if y==6 else 41 for x in range(9,13) for y in range(5,7)})
    r.tiles("BackRoof",{(x,4):38 if x==6 else 39 if x==14 else 36 for x in range(6,15)})
    r.prop("Landing","House",-5,35,tint=MUTED)
    r.prop("VerandaShadow","Dapple",27,205)
    r.prop("PeachTree","Grove",144,20,tint=MUTED)
    r.prop("BackWallTrellis","Bush",422,180)
    r.prop("Household","TeaRoom",820,36,tint=MUTED)
    r.prop("Bench","Settle",135,197)
    r.prop("Signpost","Lamp",17,137)
    r.prop("LanternPot","Pot",61,146)
    r.prop("Tyres","Tyres",274,192)
    r.prop("WheelStand","Tyres",368,186,tint=MUTED)
    r.prop("ApronShadow","Shade",616,222)
    r.prop("Workshop","RepairBay",474,39)
    r.prop("WorkshopLight","Light",513,217)
    r.prop("Lantern","Light",788,218)
    r.prop("Tools","Helmet",544,181)
    r.prop("LoanMoped","Moped",643,183)
    r.prop("GatePot","Pot",900,151)
    r.prop("SideBicycleTyres","Tyres",851,199)
    for x0,x1 in [(0,10),(12,21),(22,30)]:
        r.tiles("Parapet"+str(x0),{(x,11):38 if x==x0 else 39 if x==x1-1 else 36 for x in range(x0,x1)})
    for i,(x,asset) in enumerate([(0,"Autumn"),(99,"Bush"),(227,"Bush"),(370,"Blossoms"),(474,"Bush"),
                                    (727,"Bush"),(831,"Autumn")]):
        r.prop(f"NearShrub{i}",asset,x,318,tint=MUTED)
    r.actor("Mechanic","moped_mechanic","suzhou_moped_shop",808,254,11,1,(-48,16))
    r.marker("Next","Objectives",870,270)
    r.marker("Arrival","SpawnPoints",60,272)
    r.block("Workshops",0,0,960,232)
    r.block("Tools",540,224,606,242)
    r.block("LoanMoped",642,225,710,255)
    r.block("SideTyres",848,220,960,248)
    r.block("Landscaping",0,332,960,416)
    r.block("PotsAndBench",0,218,378,242)
    r.write(YARD)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true",help="Explicitly rebuild the quay, yard and atlases")
    if parser.parse_args().write:
        art.atlas()
        props=art.kit()
        write_kit()
        quay(props)
        yard(props)
