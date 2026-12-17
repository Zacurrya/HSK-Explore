"""Offline authoring tool. Paint only missing native scene parts, never run in the game.
Use --replace to deliberately repaint these parts. Host scenes own their actors and exits.
"""
from pathlib import Path
import base64
import json
import random
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
PARTS = ROOT / "scenes/chapter_04_hangzhou/parts"
KEYS = json.loads((ROOT / "assets/art/tilesets/hangzhou_courtyard.json").read_text())


class Place:
    def __init__(self, name, w, h, base):
        self.name, self.w, self.h = name, w, h
        self.paint = {}
        self.fittings = []
        self.blocks = []
        self.rng = random.Random("Hangzhou:" + name)
        if base:
            self.rect(base, 0, 0, w, h)

    def rect(self, key, x, y, w=1, h=1, layer="Ground"):
        target = self.paint.setdefault(layer, {})
        for j in range(y, y+h):
            for i in range(x, x+w):
                tile = key if key in KEYS else key + str(self.rng.randrange(4))
                assert KEYS[tile][2:] == [1, 1], tile
                target[i, j] = tile

    def trim(self, x, y, w, h):
        for j in range(h):
            for i in range(w):
                mask = (j == 0) + 2*(i == w-1) + 4*(j == h-1) + 8*(i == 0)
                if mask:
                    self.rect("trim"+str(mask), x+i, y+j, layer="Coping")

    def sprite(self, key, x, y, z=0, offset=0):
        # The anchor is the bottom centre at the fixture's feet, not its image centre.
        self.fittings.append((key, round(32*x), round(32*y), z, offset))

    def block(self, label, x, y, w, h):
        self.blocks.append((label, round(32*x), round(32*y), round(32*w), round(32*h)))

    def border(self, side=1, top=3, bottom=2):
        self.block("Far", 0, 0, self.w, top)
        self.block("Near", 0, self.h-bottom, self.w, bottom)
        self.block("West", 0, top, side, self.h-top-bottom)
        self.block("East", self.w-side, top, side, self.h-top-bottom)

    def front(self, x, base, width, door=-1, kind="glass", lanterns=False, roof=True):
        for i in range(width):
            tile = kind if i%4 in (1, 2) else "beam"
            if kind == "shelf" and i%4 == 0:
                tile = "slats"
            if door == i:
                tile = "doorOpen"
            if i == door-1 and door >= 1:
                tile = "doorL"
            if i == door+1 and door >= 1:
                tile = "doorR"
            self.sprite(tile, x+i+.5, base)
        for i in range(0, width+1, 4):
            if i not in (door, door+1):
                self.sprite("pillar", x+i, base)
        if roof:
            for i in range(-1, width+1):
                tile = "left" if i == -1 else ("right" if i == width else "mid")
                self.sprite("eave"+tile, x+i+.5, base, offset=-81)
        if lanterns:
            for i in [door-1, door+1] if door >= 1 else [width-2]:
                self.sprite("lantern", x+i+.5, base, offset=-16 if base==3 else -31)

    def table(self, key, x, y):
        self.sprite(key, x+1.5, y)
        self.block(key.title(), x+.04, y-1.45, 2.92, 1.4)

    def planter(self, x, y):
        self.sprite("pot", x+.5, y)
        self.block("Planter", x+.18, y-.58, .64, .55)

    def tree(self, x, y):
        self.sprite("willow"+str(self.rng.randrange(3)), x, y)
        self.block("Willow", x-.34, y-.47, .68, .46)

    def screen(self, x, y):
        self.sprite("screen", x+1, y)
        self.block("Screen", x, y-.38, 2, .38)

    def save(self):
        path = PARTS / (self.name+".tscn")
        if path.exists() and "--replace" not in sys.argv:
            return
        lines = ['[gd_scene format=4]', '',
                 '[ext_resource type="TileSet" path="res://assets/tilesets/hangzhou_courtyard.tres" id="Tiles"]',
                 '[ext_resource type="Texture2D" path="res://assets/art/tilesets/hangzhou_courtyard.png" id="Atlas"]','',
                 '[node name="District" type="Node2D"]','texture_filter = 1','y_sort_enabled = true','']
        for i,(layer, cells) in enumerate(self.paint.items()):
            # Godot TileMapLayer packed layout v0: x,y,source,atlas_x,atlas_y,alternative.
            payload = bytearray(2)
            for (x,y), key in cells.items():
                payload += struct.pack("<6h", x, y, 0, *KEYS[key][:2], 0)
            lines.extend([f'[node name="{layer}" type="TileMapLayer" parent="."]',
                          f'z_index = {-10+i}', 'tile_map_data = PackedByteArray("'+base64.b64encode(payload).decode()+'")',
                          'tile_set = ExtResource("Tiles")', 'collision_enabled = false',''])
        lines.extend(['[node name="Fittings" type="Node2D" parent="."]','y_sort_enabled = true',''])
        for i,(key,x,y,z,offset) in enumerate(self.fittings):
            u,v,w,h = [32*t for t in KEYS[key]]
            lines.extend([f'[node name="{key[0].upper()+key[1:]}{i}" type="Sprite2D" parent="Fittings"]',
                          f'position = Vector2({x}, {y})',f'z_index = {z}', 'texture = ExtResource("Atlas")',
                          f'offset = Vector2(0, {-h//2+offset})', 'region_enabled = true',
                          f'region_rect = Rect2({u}, {v}, {w}, {h})',''])
        path.write_text("\n".join(lines))
        if not self.blocks or self.name=="jixian_banks":
            return
        for group in ["Collisions","Walkable"]:
            if group == "Collisions":
                shapes = self.blocks
            else:
                # Walkable host bounds are always clipped against the named physical solids.
                shapes = [("Inside",0,0,self.w*32,self.h*32)]
            scene = ['[gd_scene format=3]', '']
            for i,(_,_,_,w,h) in enumerate(shapes):
                scene.extend([f'[sub_resource type="RectangleShape2D" id="Shape{i}"]',
                              f'size = Vector2({w}, {h})',''])
            scene.extend([f'[node name="{group}" type="Node2D"]',''])
            for i,(key,x,y,w,h) in enumerate(shapes):
                scene.extend([f'[node name="{key}{i}" type="StaticBody2D" parent="."]',
                              f'position = Vector2({x+w/2:g}, {y+h/2:g})',
                              f'collision_layer = {int(group=="Collisions")}', 'collision_mask = 0','',
                              f'[node name="Shape" type="CollisionShape2D" parent="{key}{i}"]',
                              f'shape = SubResource("Shape{i}")',''])
            out = PARTS / (self.name+"_"+group.lower()+".tscn")
            if not out.exists() or "--replace" in sys.argv:
                out.write_text("\n".join(scene))


def donghe():
    p = Place("donghe_lane",30,24,"slate")
    p.border(1,3,2)
    # Two inhabited banks of the Donghe and three chances to cross, not a linear hallway.
    p.rect("canal",17,0,4,24)
    p.rect("limestone",14,3,3,19)
    p.rect("limestone",21,3,3,19)
    for y,h in [(0,5),(7,4),(13,5),(20,4)]:
        p.block("Donghe",17,y,4,h)
        for x in [16,21]:
            p.rect("trim2" if x==16 else "trim8",x,y,1,h,"Quays")
        for i in range(h):
            p.rect("lily",17+i%2*3,y+i,layer="Lotus")
    for y in [5,11,18]:
        p.rect("limestone",16,y,6,2)
        p.rect("steps",16,y,1,2)
        p.rect("steps",21,y,1,2)
        for x in range(17,21):
            p.sprite("rail",x+.5,y+.2)
            p.sprite("rail",x+.5,y+2.2)
    p.sprite("skiff",19,10,-1)
    for x,y in [(17,4),(20,15),(17,21)]:p.rect("reed",x,y,layer="Shallows")
    p.rect("koi",19,16,layer="Shallows")
    p.rect("koi",18,3,layer="Shallows")
    p.front(0,3,8)
    p.front(8,3,9,kind="paper")
    p.front(22,3,8,4,lanterns=True)
    p.rect("steps",25,3,3)
    for x,b,w in [(1,10,6),(10,10,4),(5,17,6),(24,10,5),(24,17,5)]:
        p.block("Residence",x,b-3.76,w,3.76)
        p.front(x,b,w,kind="paper" if x==10 else "glass",lanterns=b==17)
        p.planter(x,b+.8)
    p.rect("limestone",7,3,3,11)
    p.rect("limestone",1,11,15,2)
    p.rect("limestone",2,18,14,2)
    for x,y in [(1.4,6),(13,5.35),(14.5,10.25),(2,16.8),(12.8,17.1),(23,21.7),(6,22)]:
        p.tree(x,y)
    for x in [0,29]:
        p.rect("forest",x,3,1,21)
    p.rect("forest",1,22,16,2)
    p.rect("forest",21,22,8,2)
    for x in [3,7,11,15,22,26]:
        p.sprite("fern1",x,22.4)
    return p


def interior(p, door, wall, palette):
    p.border()
    p.rect("cedar",0,0,p.w,p.h)
    p.rect(palette,1,3,p.w-2,p.h-5)
    p.front(0,3,p.w,door,wall,door>=0,False)
    for x in (0,p.w-1):
        p.rect("sill",x,3,1,p.h-3)
        for y in range(6,p.h,4):
            p.sprite("pillar",x+.5,y)
    p.rect("sill",0,p.h-2,p.w)
    p.rect("woven",1,p.h-5,6,3)
    p.rect("steps",2,p.h-2,4)
    p.rect("return",3,p.h-4 if p.w==30 else p.h-5,layer="Inlay")
    for x in (1,p.w-2):p.planter(x,4.3)


def inn():
    p = Place("courtyard_inn",30,23,"cedar")
    interior(p,26,"paper","floor")
    # Parallel galleries flank a skylit courtyard; short covered links at both ends.
    p.rect("woven",24,3,5,4)
    p.rect("runner",2,6,26)
    p.rect("runner",7,19,15)
    for x in (7,15,21):p.sprite("silk",x,3)
    for x in (2.5,13,18,24):
        p.sprite("lantern",x,3,offset=-19)
    p.rect("limestone",9,7,12,10)
    p.trim(9,7,12,10)
    p.rect("canal",11,9,8,5)
    p.trim(11,9,8,5)
    p.block("Lightwell",11,9,8,5)
    for x,y in [(11,9),(12,9),(16,13),(17,13),(18,12),(11,11),(18,9)]:
        p.rect("lily",x,y,layer="WaterGarden")
    p.rect("koi",14,11,layer="WaterGarden")
    p.rect("koi",16,10,layer="WaterGarden")
    p.rect("reed",11,13,layer="WaterGarden")
    p.rect("reed",12,13,layer="WaterGarden")
    p.rect("reed",16,9,layer="WaterGarden")
    p.sprite("mound",17.4,10.85)
    for x in [9,20]:
        for y in (8,13,17):
            p.sprite("pillar",x+.5,y)
            p.block("Column",x+.28,y-.46,.44,.46)
        p.planter(x,10)
    for x,y in [(1,9),(5,9),(22,9),(25,9),(2,15),(4,15),(22,15),(26,15)]:
        p.screen(x,y)
    p.table("keys",2,5.5)
    p.table("breakfast",10,19)
    p.table("tea_tray",23,12)
    p.table("teaboard",3,12.6)
    p.table("tea_tray",16,6)
    for x,y in [(7,6),(8,15),(27,19),(21,4.4)]:p.planter(x,y)
    return p


def tea_hills():
    p = Place("shifeng_paths",32,24,"crushed")
    p.border(1,3,2)
    p.rect("forest",0,0,32,3)
    p.rect("forest",0,3,1,21)
    p.rect("forest",31,3,1,21)
    p.rect("forest",1,22,30,2)
    p.rect("limestone",1,3,30,3)
    p.rect("limestone",1,18,30,4)
    p.rect("limestone",12,10,9,4)
    # Contour roads and staggered hill stairs, with a longer grower's branch at the west end.
    for y,h,gaps in [(6,4,[(4,7),(22,25)]),(14,4,[(8,11),(25,28)])]:
        start=1
        for a,b in gaps+[(31,31)]:
            p.rect("tea",start,y,a-start,h-1)
            p.rect("stones",start,y+h-1,a-start)
            p.block("TeaRows",start,y,a-start,h)
            if a<b:
                p.rect("steps",a,y,b-a,h)
                for x in (a-.4,b+.4):p.sprite("fern1",x,y+h)
            start=b
    # Let the planted edges follow the contours, with outcrops between paths.
    for x,y,w in [(13,5,5),(26,5,5),(1,13,5),(18,13,3)]:
        p.rect("tea",x,y,w)
        p.block("Spur",x,y,w,1)
    for x,y in [(1.4,8.6),(16,8.6),(26,8.7),(4,16.8),(19,16.9),(30,16.2)]:p.sprite("cypress",x,y)
    for x,y in [(12,9.5),(6.8,17.8),(22,17.8),(27.2,9.8)]:p.sprite("mound",x,y)
    for x,y in [(2.5,9.8),(8,10),(13,18),(14,18),(16,18),(23,18),(30,9.8)]:
        p.sprite("basket1" if int(x)%2 else "basket0",x,y)
    for x,y in [(1,10),(8,10),(30,10),(19,18),(20,18),(28,18)]:
        p.rect("tea_edge",x,y,layer="Growth")
    for i in range(26):p.rect("corner",p.rng.choice([2,12,14,15,16,17,18,20,29]),p.rng.choice([6,7,8,14,15,16]),layer="Blossom")
    p.front(23,3,8,5,"glass",True)
    p.front(9,3,7,kind="paper")
    p.rect("steps",27,3,3)
    p.table("teaboard",2,12.3)
    p.table("teaboard",5,12.3)
    p.table("tins",26,11.7)
    p.table("teaboard",6.5,21.1)
    p.rect("return",3,19,layer="Inlay")
    p.table("tins",21,20.3)
    for x,y in [(1.5,5),(19,5),(1.7,13.4),(30,12),(14,21.8),(30,20.5)]:p.tree(x,y)
    for x in (7,15,19,28):p.sprite("fern1",x,22.4)
    return p


def teahouse():
    p = Place("longjing_tasting",28,22,"floor")
    interior(p,-1,"shelf","floor")
    p.rect("woven",6,3,7,5)
    p.rect("runner",10,8,15)
    for x in (5,9,13,21,25):p.sprite("silk",x,3)
    for x in (2.5,6,12,15,23.5):p.sprite("lantern",x,3,offset=-18)
    for x in [1,2,3,4]:p.sprite("basket"+str(x%2),x+1,4.65)
    p.block("Storage",1.5,4,4,.6)
    p.rect("cedar",1,9,26,4)
    p.rect("limestone",5,13,18,4)
    # Follow a tea leaf: shaded trays, sorting screen, display tins, tasting island.
    for i in range(3):p.table("teaboard",1+3*i,10)
    p.table("tea_tray",11,6)
    p.table("tins",15,6)
    p.table("breakfast",22,8)
    p.table("tea_tray",9,15.7)
    p.table("tea_tray",17,15.7)
    p.table("tins",22,16)
    p.table("tins",22,13)
    for x,y in [(1,14),(4,14),(5,6),(17,10),(20,10),(19.7,6),(25,13)]:
        p.screen(x,y)
    for x,y in [(1,18),(6,10.9),(26,9),(20,19.6),(14,4.4)]:p.planter(x,y)
    for x,y in [(8,15.5),(13,15.5),(16,15.5),(21,15.5)]:
        p.sprite("chair",x,y)
        p.block("Stool",x-.38,y-.72,.75,.72)
    return p


def lakeside():
    p=Place("jixian_banks",34,23,None)
    # Add depth around the existing live landmark, avoiding the preserved landing and guide.
    for x,y in [(1.35,7),(1.5,12),(1.2,17),(7,21.8),(14,21.6),(20,22),(31,21.6),(32.6,13),(32.6,9)]:
        p.tree(x,y)
    for x,y in [(8,9),(9,9),(10,10),(9,10),(20,9),(21,9),(21,12),(22,12),(26,14),(23,14)]:
        p.rect("lily",x,y,layer="Lotuses")
    p.rect("return",3,18,layer="Inlay")
    # Moor the skiff on the eastern pool, not on the north causeway.
    p.sprite("skiff",23.3,11.8,-1)
    p.rect("grass",0,2,34,1,"Bank")
    p.rect("forest",0,0,34,2,"Bank")
    p.rect("steps",29,3,3,1,"Path")
    p.rect("crushed",30,1,1,2,"Path")
    for x,y in [(10,9),(8,10),(24,13)]:p.rect("reed",x,y,layer="Shallows")
    for x,y in [(22,9),(9,10),(20,13)]:p.rect("koi",x,y,layer="Shallows")
    p.sprite("mound",27,3.1)
    p.sprite("mound",15,3.05)
    for i in range(34):
        if i not in [25,26,27]:
            p.rect("forest",i,21,1,2)
        if i%3==1:
            p.sprite("fern1",i,20.85)
    for x in [0,33]:p.rect("forest",x,3,1,17)
    for x in (1,5,9,13,17,21,25,32):p.sprite("willow"+str(x%3),x,3.1)
    return p


def road(name, canal):
    p=Place(name,30,13,"sky")
    p.rect("canal" if canal else "tea",0,4,30,3)
    for i in range(8):
        p.sprite("ridge"+str(i%3),2+i*4,4.4,-6)
        if i in ([0,1,5,6] if canal else [1,6]):
            p.sprite("roofline",2+i*4,4.8,-5)
    if canal:
        p.sprite("skiff",12.5,6.6,-3)
    else:
        p.rect("stones",0,6,30)
    p.rect("shore",0,6,30,1,"Verge")
    p.rect("road",0,7,30,4)
    p.rect("grass",0,11,30,2)
    p.block("RoadEdge",0,0,30,7)
    p.block("RoadEdge",0,11,30,2)
    for x in range(0,30,2):
        p.rect("stripe",x,8,layer="Stripes")
        p.sprite("rail",x+.5,7,-2)
        p.sprite("rail",x+1.5,7,-2)
        if x in ((0,6,16,24,28) if canal else (2,6,10,18,24,26)):p.sprite(("willow"+str(x//6%3)) if canal else "cypress",x,7,-1)
        p.sprite("fern"+str(x%3),x+.5,12,-1)
        if not canal and x%8==4:p.sprite("mound",x+.5,12.3,-1)
    for x in (1,7,11,23,25):
        if canal:p.rect("reed",x,5,layer="RiverStone")
        else:p.sprite("mound",x,6.5,-3)
    return p


if __name__ == "__main__":
    for place in (donghe(), inn(), tea_hills(), teahouse(), lakeside(),
                  road("canal_road",True), road("mountain_road",False)):
        place.save()
