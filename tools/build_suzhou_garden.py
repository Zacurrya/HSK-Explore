"""Export just the two native garden environments to a staging directory.

Run after paint_suzhou_garden.py; inspect differences before copying into
scenes/chapter_03_suzhou/. Only the native environment, owned collisions and
garden visitor are generated. Existing spawn, objective and exit markers
are lifted intact from the checked-in scene, including any editor adjustments.
"""
import argparse
import base64
import json
import re
import struct
from pathlib import Path
from random import Random

ROOT = Path(__file__).resolve().parents[1]
SCENES = ROOT/"scenes/chapter_03_suzhou"
key = json.loads((ROOT/"assets/art/tilesets/suzhou_garden.json").read_text())
arg = argparse.ArgumentParser(description=__doc__)
arg.add_argument("--out",type=Path,required=True)
out = arg.parse_args().out.resolve()
assert out != SCENES, "Export to a staging directory, then inspect the diff."
out.mkdir(parents=True,exist_ok=True)
rng = Random(537)
pick = rng.choice


class Court:
    def __init__(self,stage,cols,rows):
        self.cols, self.rows = cols,rows
        self.file = f"day_suzhou_{stage}.tscn"
        old = (SCENES/self.file).read_text()
        self.head = [old.splitlines()[0],"",
                     '[ext_resource type="TileSet" path="res://assets/tilesets/suzhou_garden.tres" id="Kit"]']
        if stage=="garden":
            self.head += ['[ext_resource type="PackedScene" path="res://scenes/shared/interaction_bubble.tscn" id="Bubble"]',
                          '[ext_resource type="Script" path="res://scripts/chapter_03_suzhou/garden_visitor.gd" id="Visitor"]']
        def section(label):
            return re.search(r'\[node name="'+label+r'"[^\n]+',old).group()
        self.layers = ["",section("DaySuzhou\\w+"),'texture_filter = 1',
                       f'metadata/native_chunks = PackedStringArray("airport_floor", "day_suzhou_{stage}")',
                       'metadata/world_origin_x = 0','metadata/scroll_x = true',
                       f'metadata/world_width = {cols*32}',f'metadata/world_height = {rows*32}',
                       'metadata/native_click_navigation = true',"",section("Environment")]
        self.npcs = ["",section("NPCs")]
        self.bodies = ["",section("Collisions")]
        self.anchors = old[old.index('[node name="SpawnPoints"'):].rstrip()
        self.ground = {(x,y):"sky" if y<4 else "water"+str(rng.randrange(4)) if y<6
                       else "flag"+str(rng.randrange(4)) for x in range(cols) for y in range(rows)}

    def layer(self,name,cells,dx=0,dy=0):
        data = bytearray(b"\0\0")
        for (x,y),item in cells.items():
            i,j,w,h = key[item]
            data.extend(struct.pack("<6h",x,y,0,i,j,0))
        self.layers.extend(["",f'[node name="{name}" type="TileMapLayer" parent="Environment"]',
                            f'position = Vector2({dx}, {dy})',
                            f'tile_map_data = PackedByteArray("{base64.b64encode(data).decode()}")',
                            'tile_set = ExtResource("Kit")'])

    def prop(self,name,tile,x,y):
        w,h = key[tile][2:]
        self.layer(name,{(0,0):tile},x+16*(w-1),y+16*(h-1))

    def pool(self,name,kind,inside):
        # The same 4-corner family makes winding coves and nested paths.
        cells = {}
        for x in range(self.cols):
            for y in range(self.rows):
                mask = sum(1<<j for j,p in enumerate([(x,y),(x+1,y),(x+1,y+1),(x,y+1)]) if inside(*p))
                if mask==15 and kind=="bank":
                    cells[x,y] = "water"+str(rng.randrange(4))
                elif mask:
                    cells[x,y] = kind+str(mask)
        self.layer(name,cells)

    def block(self,label,x,y,w,h):
        self.head.extend(["",f'[sub_resource type="RectangleShape2D" id="{label}"]',
                          f"size = Vector2({w}, {h})"])
        self.bodies.extend(["",f'[node name="{label}" type="StaticBody2D" parent="Collisions"]',
                            f"position = Vector2({x+w/2:g}, {y+h/2:g})",
                            "",f'[node name="Shape" type="CollisionShape2D" parent="Collisions/{label}"]',
                            f'shape = SubResource("{label}")'])

    def save(self):
        (out/self.file).write_text("\n".join(self.head+self.layers+self.npcs+self.bodies+["",self.anchors,""]))

    def arcades(self,name,x,y,n):
        cells = {}
        for i in range(n):
            cells[i,0] = "eave_left" if i==0 else "eave_right" if i==n-1 else "eave_run"
            cells[i,1] = "lintel"
            cells[i,3] = "gallery"
            if i%3==0 or i==n-1:
                cells[i,1] = "post_cap"
                cells[i,2] = "post"
                cells[i,3] = "post_foot"
        self.layer(name,cells,x,y)

    def rail(self,name,x,y,n):
        self.layer(name,{(i,0):"rail_left" if not i else "rail_right" if i==n-1 else "rail_run"
                         for i in range(n)},x,y)

    def wall(self,name,x,y,n):
        cells = {}
        for i in range(n):
            cells[i,0] = "cap_left" if i==0 else "cap_right" if i==n-1 else "cap_run"
            cells[i,1] = "wall_left" if not i else "wall_right" if i==n-1 else "wall"
            cells[i,2] = "wall_base"
        self.layer(name,cells,x,y)


def gate_court():
    c = Court("garden",20,12)
    c.layer("EntryStones",c.ground)
    c.pool("ApproachGravel","pea",lambda x,y: y>=7 and (8<=x<=12 or y in (8,9)))
    c.pool("WisteriaBed","turf",lambda x,y:y==6 and (x<=7 or x>=14) or y==7 and (x<3 or 5<=x<=6 or x>15))
    c.pool("ForegroundBeds","turf",lambda x,y: y>=10 and (x<=5 or x>=15))
    c.pool("EasternInlet","bank",lambda x,y:y>=11 and (x<=3 or x>=17))
    c.prop("PebbleLotus","medallion",250,239)
    for x in range(-2,20,6):
        c.prop("Grove"+str(x+2),"distant_grove",32*x,9)
    c.prop("WesternPine","pine",69,-7)
    c.prop("NorthernPine","pine",346,-8)
    c.prop("DistantSteps","reflection_rail",252,112)
    c.prop("ThroughTheGate","lotus0",273,122)
    c.prop("EasternWillow","willow",496,14)
    c.layer("FarPath",{(i,0):"step_run" for i in range(6)},216,169)
    c.wall("WestScreen",-6,96,8)
    c.wall("EastScreen",378,96,9)
    for x in [88,170,418,503]:
        c.prop("LeakyWindow"+str(x),"lattice",x,113)
    c.prop("MoonGate","moon_gate",234,39)
    c.layer("Threshold",{(0,0):"step_left",(1,0):"step_run",(2,0):"step_right"},266,193)
    c.prop("Wisteria","wisteria",-8,54)
    c.prop("Bamboo","bamboo",-14,92)
    c.prop("ScholarStone","taihu",488,96)
    c.prop("Azalea","bush1",4,162)
    c.prop("Fern","bush0",147,165)
    c.prop("RockFoot","bush0",451,154)
    c.prop("GoldenBush","bush2",561,167)
    c.prop("LeftLotus","lotus2",-14,308)
    c.prop("RightLotus","lotus1",556,315)
    c.prop("LeftBank","bush0",83,286)
    c.prop("RightBank","bush1",463,290)
    c.block("BambooRoot",0,179,109,45)
    c.block("AzaleaBed",142,178,94,49)
    c.block("Taihu",446,171,194,59)
    c.block("WestInlet",0,315,166,69)
    c.block("EastInlet",473,315,167,69)
    c.npcs.extend(["",'''[node name="GardenVisitor" type="Node2D" parent="NPCs"]
position = Vector2(400, 197)

[node name="Sprite" type="Sprite2D" parent="NPCs/GardenVisitor"]
position = Vector2(-19, -57)
scale = Vector2(0.59375, 0.59375)
centered = false
region_enabled = true
region_rect = Rect2(0, 0, 64, 96)
script = ExtResource("Visitor")

[node name="InteractionBubble" parent="NPCs/GardenVisitor" instance=ExtResource("Bubble")]
position = Vector2(3, -65)
kind = "orange"
story_stage = "suzhou_garden"
room_keys = PackedStringArray("day_suzhou_garden")
interaction_offset = Vector2(-38, 83)'''])
    c.save()


def lotus_court():
    c = Court("pond",28,15)
    c.layer("StoneAndSky",c.ground)
    # A tapered waterside spur and a second walk across a narrow inlet.
    edge = [6,6,6,7,7,8,8,8,7,7,7,6,6,6,7,7,8,8,9,9,8,8,7,7,6,6,6,6,6]
    c.pool("Waterline","bank",lambda x,y: 4<=y<=edge[x])
    c.pool("SouthernReach","bank",lambda x,y: y>=13 or y>=11 and (x<=4 or x>=22)
           or y==12 and (x<=9 or x>=18) or y>=9 and 18<=x<=19)
    c.pool("ViewingWalk","pea",lambda x,y: (x<5 and y in (8,9)) or
           (4<=x<=10 and y in (9,10)) or (x>9 and x<16 and y in (8,9,10)))
    c.pool("GardenEdge","turf",lambda x,y: (y==6 and (x<=3 or x>22)) or (y==7 and x>=26)
           or (y==11 and 11<=x<=14) or (x>=25 and y==10))
    for x in range(-2,28,6):
        c.prop("FarTree"+str(x+2),"distant_grove",x*32,14)
    c.wall("Boundary",0,43,7)
    c.wall("FarWall",409,43,16)
    c.prop("BorrowedGrove","distant_grove",211,42)
    c.arcades("WaterCorridor",-12,15,7)
    c.arcades("EasternCorridor",528,13,13)
    for i,(x,y,item) in enumerate([
            (122,-18,"pine"),(569,-5,"pine"),(456,-30,"willow"),(-12,19,"willow"),
            (214,24,"pavilion"),(215,180,"pavilion_glint"),
            (397,39,"taihu"),(137,114,"bush0"),(93,106,"bush2"),(435,99,"bush0"),
            (507,116,"bush1"),(607,112,"bush0"),(763,24,"pine"),(-23,78,"bamboo"),(43,154,"bush0"),
            (698,72,"bamboo"),(754,90,"taihu"),(795,166,"bush1"),
            (75,124,"lotus0"),(408,132,"lotus2"),(554,133,"lotus1"),(630,151,"lotus0"),
            (203,181,"glisten"),(292,184,"koi0"),(326,173,"koi1"),(153,160,"koi1"),
            (158,181,"lotus2"),(511,174,"glisten"),(501,184,"lotus0"),(570,215,"lotus1"),
            (590,198,"koi0"),(31,326,"lotus1"),(207,353,"lotus2"),(429,406,"lotus1"),
            (246,396,"koi1"),(365,418,"glisten"),(653,340,"lotus2"),(805,327,"lotus0")]):
        c.prop(item.title()+"View"+str(i),item,x,y)
    c.layer("FishTerrace",{(x,y):"wood" for x in range(4) for y in range(2)},337,209)
    c.prop("FishApron","deck_foot",337,255)
    c.layer("DeckStair",{(0,0):"step_left",(1,0):"step_run",(2,0):"step_right"},354,267)
    c.rail("FishRail",338,181,4)
    c.rail("InletRail",134,227,3)
    c.rail("EastRail",704,313,6)
    c.rail("EndRail",292,382,7)
    c.layer("StoneBridge",{(x,y):"span" for x in range(6) for y in range(2)},499,299)
    c.rail("NorthRail",547,268,4)
    c.rail("SouthRail",498,351,6)
    c.prop("Underplanting","bush2",361,318)
    c.prop("EasternBed","bush0",807,286)
    for name,x,y,w,h in [
            ("Reeds",0,129,101,84),("Bank",106,126,46,104),
            ("RockBank",148,132,91,133),("FishReeds",235,123,101,114),
            ("FishTerrace",331,124,138,88),("SoutheastBank",463,136,47,118),
            ("BridgeWest",500,109,52,153),("BridgeNorth",551,109,132,188),("BridgeEast",682,123,63,109),
            ("Rockery",748,126,148,101),("NearWater",0,337,149,144),
            ("NearSpring",146,373,159,109),("ShrubBed",359,348,94,56),
            ("SouthWater",301,402,216,78),("BridgeSouth",497,360,206,121),
            ("EastBank",676,338,220,142),("EastRoses",817,316,79,30)]:
        c.block(name,x,y,w,h)
    c.save()


gate_court()
lotus_court()
