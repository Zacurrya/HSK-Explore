"""Original 32px, no-margin Yuzhong lane and family hotpot materials."""
from pathlib import Path
from PIL import Image, ImageDraw
import random

ROOT=Path(__file__).resolve().parents[1]
atlas=Image.new("RGBA",(384,128))
names=[]

def tile(name,paint):
    i=len(names); names.append(name)
    img=Image.new("RGBA",(32,32))
    paint(ImageDraw.Draw(img),random.Random(2609+i))
    atlas.paste(img,(i%12*32,i//12*32))

def face(d,r,base,light,ditch,unit=8, width=16):
    d.rectangle((0,0,31,31), fill=ditch)
    for row in range((32+unit-1)//unit):
        y=row*unit
        for x in range(-(row%2)*(width//2),32,width):
            c=r.choice([base,base,base,light])
            d.rectangle((x,y,x+width-2,min(y+unit-2,31)),fill=c)
            if r.randrange(3):
                d.line((x+2,y+1,x+width-4,y+1),fill=light)
            for n in range(4):
                d.point((x+r.randrange(2,width-2),y+r.randrange(2,unit-1)),fill=base)

for i in range(4):
    tile("stone_"+str(i),lambda d,r,i=i:face(d,r,["#656e65","#677168","#626c65","#627168"][i],"#778175","#505b56",8,16))
for i in range(3):
    tile("tile_"+str(i),lambda d,r,i=i:face(d,r,["#8f7768","#967a6c","#947a68"][i],"#a48873","#625448",8,16))
tile("brick",lambda d,r:face(d,r,"#414f4d","#505d57","#35423f",6,12))
tile("brick_light",lambda d,r:face(d,r,"#59605a","#6a7166","#49544d",6,12))
tile("coping",lambda d,r:face(d,r,"#828978","#a2a391","#59655b",8,16))
tile("plaster",lambda d,r:face(d,r,"#a28e74","#ac997d","#998971",16,24))
tile("dark",lambda d,r: d.rectangle((0,0,31,31),fill="#283635"))

def beam(d,r):
    d.rectangle((0,0,31,31),fill="#664d3b")
    d.rectangle((0,1,31,5),fill="#8d6b47")
    for y in (7,9,17,18,28):
        d.line((0,y,31,y),fill="#514036")
    d.line((0,28,31,28),fill="#986b46")
tile("beam",beam)

def lit(d,r):
    beam(d,r)
    d.rectangle((3,3,28,25),fill="#333934")
    d.rectangle((6,6,25,23),fill="#ddaf64")
    for x in (10,20):
        d.line((x,5,x,24),fill="#624733",width=2)
    d.line((5,17,26,17),fill="#7b5840",width=2)
    d.line((5,25,27,25),fill="#a2704a")
tile("lattice",lit)

def door(d,r):
    d.rectangle((0,0,31,31),fill="#7a5943")
    d.rectangle((3,4,28,31),fill="#302b29")
    d.rectangle((6,6,25,31),fill="#4a4035")
    for x in (7,24): d.line((x,6,x,31),fill="#cf9a55")
    d.line((4,7,27,7),fill="#e0b67b")
    d.point((15,24),fill="#d4a05d")
tile("door",door)

def roof(d,r):
    d.rectangle((0,0,31,31),fill="#344546")
    for x in range(1,32,6):
        d.line((x,0,x,23),fill="#62706a",width=2)
        d.line((x+2,0,x+2,23),fill="#273638",width=2)
    d.rectangle((0,24,31,28),fill="#263737")
    d.line((0,24,31,24),fill="#839089")
    d.line((0,30,31,30),fill="#27302f",width=2)
tile("roof",roof)

def awning(d,r,red):
    d.rectangle((0,3,31,28),fill="#6f3332" if red else "#59684d")
    for x in (0,8,16,24):
        d.rectangle((x,3,x+4,28),fill="#ac5041" if red else "#a08f5e")
    d.line((0,4,31,4),fill="#e49569" if red else "#c8b479")
    d.line((0,24,31,24),fill="#493937",width=2)
    for x in (0,8,16,24):
        d.line((x,28,x+4,31),fill="#a3674f" if red else "#aea477",width=2)
tile("awning_red",lambda d,r:awning(d,r,True))
tile("awning_gold",lambda d,r:awning(d,r,False))

def stair(d,r):
    for y in (0,8,16,24):
        d.rectangle((0,y,31,y+7),fill="#777b70")
        d.line((0,y+1,31,y+1),fill="#a5a597")
        d.line((0,y+7,31,y+7),fill="#4d524e")
        d.line((12+y%16,y+2,12+y%16,y+6),fill="#575951")
tile("stair",stair)

def drain(d,r):
    d.rectangle((0,11,31,22),fill="#373d39")
    d.line((0,11,31,11),fill="#93917b")
    for x in range(2,32,5): d.line((x,14,x,19),fill="#6f786c",width=2)
    d.line((0,22,31,22),fill="#9ca58a")
tile("drain",drain)

def lantern(d,r):
    d.line((16,0,16,8),fill="#bf9960",width=2)
    d.ellipse((10,8,22,23),fill="#e9a35a",outline="#743c39",width=2)
    d.line((16,10,16,20),fill="#f6b86b")
    d.line((14,24,18,24),fill="#73443c",width=2)
    d.line((16,26,16,29),fill="#d48c42")
tile("lantern",lantern)

def foliage(d,r):
    d.ellipse((2,17,29,29),fill="#303c38")
    d.rectangle((11,15,21,27),fill="#845c49")
    d.line((11,23,21,23),fill="#a57658")
    for x,y in ((7,8),(16,10),(23,6),(15,4),(20,12)):
        d.ellipse((x-4,y-1,x+4,y+7),fill=r.choice(["#687753","#576849","#818958"]))
tile("planter",foliage)

def tray(d,r):
    d.rectangle((1,13,30,25),fill="#5b4738")
    d.rectangle((2,14,28,20),fill="#a1744e")
    for x in (4,12,20):
        d.ellipse((x,14,x+5,18),fill=r.choice(["#d2b783","#aa6652","#9d9d6c"]))
    d.rectangle((4,25,6,31),fill="#432f28")
    d.rectangle((24,25,26,31),fill="#432f28")
tile("tray",tray)
tile("counter",lambda d,r:face(d,r,"#785a46","#9a7554","#4e4337",8,16))
tile("wall_shop",lambda d,r:face(d,r,"#8b7562","#ab8d71","#655748",16,24))
tile("rug",lambda d,r:face(d,r,"#8d4845","#ab6654","#6a3d3e",8,16))

p=ROOT/"assets/art/tilesets/chongqing/yuzhong_food.png"
atlas.save(p,optimize=True)
t=['[gd_resource type="TileSet" format=3]','','[ext_resource type="Texture2D" path="res://assets/art/tilesets/chongqing/yuzhong_food.png" id="1"]','','[sub_resource type="TileSetAtlasSource" id="Yuzhong"]','texture = ExtResource("1")','texture_region_size = Vector2i(32, 32)']
t.extend(f'{i%12}:{i//12}/0 = 0' for i in range(len(names)))
t.extend(['','[resource]','tile_size = Vector2i(32, 32)','sources/0 = SubResource("Yuzhong")'])
(ROOT/"assets/tilesets/chongqing_food.tres").write_text("\n".join(t)+"\n")
(ROOT/"assets/art/tilesets/chongqing/yuzhong_food_index.json").write_text(__import__("json").dumps({n:[i%12,i//12] for i,n in enumerate(names)},indent=2)+"\n")
