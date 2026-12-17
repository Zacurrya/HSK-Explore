"""Explicit offline scene writer. Run paint_inn_fixtures first.
No existing map is rebuilt; --replace opts in to replacing just these four new interiors.
"""
from argparse import ArgumentParser
from base64 import b64encode
import json
from pathlib import Path
from struct import pack
from random import Random

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/art"
tiles = json.loads((ART/"tilesets/wayside_inns.json").read_text())
props = json.loads((ART/"props/wayside_inns.json").read_text())
INN_TEXTURE = '[ext_resource type="Texture2D" path="res://assets/art/props/wayside_inns.png" id="InnArt"]'
ROOM_KIT = '[ext_resource type="TileSet" path="res://assets/tilesets/wayside_inns.tres" id="InnTile"]'
SUN = '[ext_resource type="Script" path="res://scripts/journey/inn_light.gd" id="Daylight"]'
FRONTAGE = '[ext_resource type="Texture2D" path="res://assets/art/props/chongqing_streets/yuzhong.png" id="Stalls"]'
ACTORS = '''[ext_resource type="Texture2D" path="res://assets/art/characters/crowds/residents.png" id="Locals"]
[ext_resource type="PackedScene" path="res://scenes/shared/interaction_bubble.tscn" id="Bubble"]'''


def artwork(name, x, y, key, parent="Environment", hidden=False):
    source = "InnArt"
    if isinstance(key, int):
        source="Stalls"
        rect=(key%6*96,key//6*96,96,96)
    else:
        rect=props[key]
    hide = "visible = false\n" if hidden else ""
    return f'''[node name="{name}" type="Sprite2D" parent="{parent}"]
{hide}position = Vector2({x}, {y})
centered = false
texture = ExtResource("{source}")
region_enabled = true
region_rect = Rect2({", ".join(map(str,rect))})
region_filter_clip_enabled = true

'''


class Inn:
    def __init__(self, name, floor, wall, width=640, daylight=True):
        self.name = name
        self.width = width
        self.extras = [INN_TEXTURE,ROOM_KIT]
        if daylight:self.extras.append(SUN)
        self.blocks = []
        self.spawns = {}
        self.exits = {}
        self.hooks = {}
        self.targets = {}
        self.actors = ""
        self.art = ""
        rng = Random(411)
        n = width//32
        self.layer("Boards",{(x,y):floor+str(rng.randrange(4)) for x in range(n) for y in range(12)})
        self.layer("BackWall",{(x,y):wall+"_"+("cornice" if y==1 else "base" if y==4 else "field")
                               for x in range(n) for y in range(5)})
        edges={}
        for x in range(n):
            for y in range(11):
                edge=("n" if y==0 else "s" if y==10 and x not in (9,10) else "")
                edge+=("w" if x==0 else "e" if x==n-1 else "")
                if edge:edges[x,y]="trim_"+edge
        self.layer("Trim",edges)
        self.block("North",0,0,width,160)
        self.block("Left",0,160,16,200)
        self.block("Right",width-16,160,16,200)
        self.block("Bottom",0,332,width,30)

    def layer(self,name,grid):
        raw = pack("<h",0)+b"".join(pack("<hhhhhh",x,y,0,*tiles[key],0) for (x,y),key in grid.items())
        self.art+=f'''[node name="{name}" type="TileMapLayer" parent="Environment"]
tile_set = ExtResource("InnTile")
tile_map_data = PackedByteArray("{b64encode(raw).decode()}")

'''

    def item(self, *args, **kwargs):
        self.art+=artwork(*args,**kwargs)

    def window(self,x,city):
        self.item("Night",x,61,city+"_pm")
        self.item("Morning",x,61,city+"_am",hidden=True)
        self.item("Sunlight",x-26,158,"sunbeams",hidden=True)

    def block(self,name,x,y,w,h):
        self.blocks.append((name,x,y,w,h))

    def npc(self,name,at,style,action="",approach=None,kind="orange"):
        if ACTORS not in self.extras:self.extras.append(ACTORS)
        x,y = at
        row,face = style
        self.actors+=f'''[node name="{name}" type="Node2D" parent="NPCs"]
position = Vector2({x}, {y})

[node name="Shadow" type="Polygon2D" parent="NPCs/{name}"]
polygon = PackedVector2Array(-11,-2,-7,-4,6,-4,11,-1,9,2,-8,2)
color = Color(0.13,0.16,0.20,0.32)

[node name="Sprite" type="Sprite2D" parent="NPCs/{name}"]
position = Vector2(0, -27)
scale = Vector2(0.5625, 0.5625)
texture = ExtResource("Locals")
region_enabled = true
region_rect = Rect2({face*64}, {row*96}, 64, 96)
region_filter_clip_enabled = true

'''
        self.block(name,x-11,y-5,22,10)
        if not action:return
        self.hooks[action]=approach
        self.actors+=f'''[node name="InteractionBubble" parent="NPCs/{name}" instance=ExtResource("Bubble")]
position = Vector2(0, -61)
kind = "{kind}"
dialogue_id = "chongqing.stay.{action}"
interaction_offset = Vector2(0, 61)
room_keys = PackedStringArray("{self.name}")
metadata/manual_prompt = true

'''

    def write(self,replace):
        chapter = "chapter_09_chongqing" if self.name.startswith("cq_") else "chapter_06_jingdezhen"
        path = ROOT / "scenes" / chapter / (self.name+".tscn")
        if path.exists() and not replace:raise FileExistsError(path)
        out = "[gd_scene format=3]\n\n"+"\n".join(self.extras)+"\n\n"
        for key,x,y,w,h in self.blocks:
            out+=f'[sub_resource type="RectangleShape2D" id="Box_{key}"]\nsize = Vector2({w}, {h})\n\n'
        out+=f'''[node name="{self.name}" type="Node2D"]
texture_filter = 1
metadata/world_width = {self.width}
metadata/world_height = 360
metadata/native_region = true
metadata/native_click_navigation = true
'''
        if SUN in self.extras:out+='script = ExtResource("Daylight")\n'
        out+='\n[node name="Environment" type="Node2D" parent="."]\n\n'+self.art
        out+='[node name="NPCs" type="Node2D" parent="."]\n\n'+self.actors
        for group,entries in [("SpawnPoints",self.spawns),("Exits",self.exits),("EncounterAnchors",self.hooks),("Objectives",self.targets)]:
            out+=f'[node name="{group}" type="Node2D" parent="."]\n\n'
            for key,(x,y) in entries.items():
                out+=f'[node name="{key}" type="Marker2D" parent="{group}"]\nposition = Vector2({x}, {y})\n\n'
        out+='[node name="Collisions" type="Node2D" parent="."]\n\n'
        for key,x,y,w,h in self.blocks:
            out+=f'''[node name="{key}" type="StaticBody2D" parent="Collisions"]
position = Vector2({x+w/2}, {y+h/2})

[node name="Shape" type="CollisionShape2D" parent="Collisions/{key}"]
shape = SubResource("Box_{key}")

'''
        path.write_text(out.rstrip()+"\n")


def lobby():
    r = Inn("cq_inn_lobby","jade","green")
    r.window(236,"clock")
    r.item("KeyHooks",99,68,"slots")
    r.item("Lift",500,64,"lift")
    r.item("Palm",17,92,"palm")
    r.item("Lamp",63,12,"wick")
    r.item("LiftLight",450,10,"wick")
    r.item("Seats",501,233,"armchair")
    r.item("Tea",566,205,"lamp")
    r.item("Doormat",272,296,"door_mat")
    r.item("ReceptionRug",81,181,"rug")
    r.npc("MeiLin",(178,174),(10,0),"inn_desk",(176,232))
    r.actors+=artwork("BellDesk",-96,-23,"lobby_desk","NPCs/MeiLin")
    r.block("Counter",82,151,192,54)
    r.block("Seats",501,232,110,65)
    r.block("Leaves",23,151,49,32)
    r.spawns={"from_plaza":(318,263),"from_room":(464,205),"from_bayi":(320,263)}
    r.exits={"inn_lift":(546,181),"inn_front":(320,310)}
    return r


def guestroom(blue=False):
    r = Inn("potters_room" if blue else "cq_clock_room","porcelain" if blue else "elm","blue" if blue else "ochre")
    r.window(125 if blue else 248,"kilns" if blue else "clock")
    x=434 if blue else 89
    r.item("BedsideMat",x-31,178,"rug")
    r.item("Quilt",x,105,"blue_bed" if blue else "green_bed")
    r.item("Light",x-45 if blue else x+126,100,"lamp")
    r.block("Mattress",x+4,160,120,69)
    r.block("Cabinet",x-45 if blue else x+126,155,46,23)
    desk = 32 if blue else 478
    r.item("TeaAndSketch",desk,118,"teadesk")
    r.block("Table",desk,153,144,45)
    r.item("Fronds",562 if blue else 18,112,"palm")
    r.block("Palm",566 if blue else 23,150,47,55)
    r.item("Chair",195 if blue else 405,182,"armchair")
    r.block("Chair",195 if blue else 405,184,64,57)
    if blue:
        r.item("LocalGlazes",447,42,"vases")
        r.item("Pendant",11,18,"wick")
    else:
        r.item("RiverPainting",494,61,"river_print")
    r.item("Threshold",272,296,"door_mat")
    r.item("Helmet",112 if blue else 488,107,"helmet")
    if blue:
        r.spawns={"Arrival":(320,269),"Wake":(410,229)}
        r.exits={"potters_room_ceramics_district":(320,309)}
        r.targets={"potters_room":(408,219),"potters_morning":(320,309)}
    else:
        r.spawns={"from_desk":(320,264)}
        r.exits={"down_to_desk":(320,310)}
        r.hooks={"sleep":(235,216),"window":(331,180)}
    return r


def breakfast():
    r=Inn("cq_bayi_lane","porcelain","ochre",960,False)
    r.extras.append(FRONTAGE)
    r.item("StreetDoor",46,96,"entrance")
    r.item("Kitchen",212,64,"tea_window")
    r.item("BunShop",340,64,"awning")
    r.item("KitchenEast",468,64,"tea_window")
    r.item("Deli",672,111,10)
    r.item("Market",776,108,11)
    for i,x in enumerate([94,190,574,670,766,862]):
        r.item("Lanterns"+str(i),x,4,8)
    for i,x in enumerate([119,607,857]):
        r.item("Tree"+str(i),x,91,0)
        r.block("Tree"+str(i),x+21,161,55,27)
    for i,x in enumerate([8,104,281,507,603,712,808]):
        r.item("Flowers"+str(i),x,229,4)
        r.block("Pot"+str(i),x,299,96,30)
    r.block("Fruit",692,154,162,49)
    r.block("Food",350,150,100,61)
    r.npc("Baker",(403,176),(9,0),"breakfast",(400,229),"blue")
    r.actors+=artwork("Basket",-49,-26,"bamboo","NPCs/Baker")
    r.item("SteamA",350,73,26)
    r.item("SteamB",382,68,26)
    r.npc("Runner",(579,212),(13,1),"runner",(546,220),"white")
    r.npc("Guide",(767,245),(19,1),"share_buns",(730,245))
    r.npc("Customer",(252,175),(28,2))
    r.npc("Vendor",(506,168),(22,0))
    r.npc("Walker",(301,271),(21,3))
    r.item("StreetLamp",839,216,6)
    r.block("Lamp",880,296,18,17)
    r.spawns={"from_lobby":(95,218)}
    r.exits={"back_desk":(78,172),"back_square":(917,251)}
    return r


if __name__=="__main__":
    parser=ArgumentParser()
    parser.add_argument("--replace",action="store_true")
    for spec in (lobby(),guestroom(),guestroom(True),breakfast()):
        spec.write(parser.parse_args().replace)
