"""Offline authoring tool for the mountain pass. Existing scenes are never overwritten."""
import base64
import math
import random
import struct
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CHAPTER = ROOT / "scenes/chapter_05_huangshan"
ART = ROOT / "assets/art/backgrounds"
rng = random.Random(527)


def panorama(storm):
    """Pixel ridges in the rain, opening onto the river and whitewashed villages."""
    width = 2048 if storm else 1920
    dest = ART / ("storm_peaks.png" if storm else "river_descent.png")
    if dest.exists():
        return
    im = Image.new("RGB", (width, 224))
    d = ImageDraw.Draw(im)
    sky = ["#597488", "#78919f", "#8da6b1", "#a7bdbe", "#b5cdcc"] if storm else [
        "#85b7c4", "#a5caca", "#d2dbbe", "#f6dfa7", "#ffedc6"]
    for i, c in enumerate(sky):
        d.rectangle((0, i*26, width, 224), c)
        for _ in range(80):
            x, y = rng.randrange(width), i*26 - rng.randrange(10)
            d.rectangle((x, y, x+rng.randrange(16, 82), y+rng.randrange(1, 6)), c)
    if not storm:
        d.ellipse((920, 51, 974, 105), "#fff6cc")
    for k, (light, shadow) in enumerate([
            ("#9baeb3", "#8199a9"), ("#758f9e", "#617d8e"), ("#516d81", "#405f74")
    ] if storm else [
            ("#aec1ae", "#93afa7"), ("#89a698", "#68958a"), ("#548878", "#376f68")
    ]):
        x = -40
        while x < width:
            w = rng.randint(52, 150) if storm else rng.randint(110, 210)
            y = rng.randint(30, 92) + k*29 if storm else rng.randint(73, 112) + k*17
            top = x + w//2
            if storm:
                contour = [(x-48, 192),(x+4, y+40),(top-18,y+28),(top-10,y+5),
                           (top,y),(top+15,y+4),(top+23,y+29),(x+w,y+52),(x+w+48,192)]
            else:
                contour = [(x-70, 192),(top-64,y+24),(top-38,y+7),(top,y),
                           (top+28,y+6),(top+72,y+33),(x+w+70,192)]
            d.polygon(contour, light)
            d.polygon([(top,y),(top+7,y+14),(top-5,y+31),(top+11,y+57),
                       (top-17,192)] + contour[-1:len(contour)//2:-1], shadow)
            if storm:
                for _ in range(10):
                    dx = rng.randrange(-13,10)
                    dy = rng.randrange(22,54)
                    d.line((top+dx,y+dy,top+dx-6,y+dy+rng.randrange(9,54)),shadow,2)
            for _ in range(12):
                px = rng.randrange(top-10, top+10)
                py = y + abs(px-top)//2 - rng.randrange(3)
                d.rectangle((px,py,px+3,py+4), shadow)
            x += w
        haze = ["#b1c3c6","#94aab0","#6b8798"][k] if storm else ["#e5deb6","#b3c6a5","#8faf9e"][k]
        for _ in range(86):
            x,y = rng.randrange(width), rng.randrange(100,140)+k*23
            d.rectangle((x,y,x+rng.randrange(16,110),y+2),haze)
    if not storm:
        d.rectangle((0,165,width,223),"#639b9c")
        for _ in range(500):
            x,y = rng.randrange(width), rng.randrange(165,222)
            d.line((x,y,x+rng.randrange(5,41),y),rng.choice(["#478584","#8db5af","#d4d6ac"]))
        for center in [785,1280,1605,1895]:
            for i in range(9):
                x,y = center + rng.randrange(-76,76), rng.randrange(126,156)
                d.rectangle((x,y,x+31,165),"#ede2c1")
                d.rectangle((x+20,y,x+31,165),"#cbbca2")
                d.polygon([(x-3,y+2),(x+3,y-5),(x+26,y-5),(x+34,y+2)],"#334755")
                for dx in [3,10,24]:
                    d.rectangle((x+dx,y+5,x+dx+3,y+10),"#4a4140")
            d.rectangle((center-81,164,center+110,168),"#486859")
    for _ in range(380):
        x,y = rng.randrange(width),rng.randrange(156 if storm else 201,214)
        d.ellipse((x-24,y,x+24,y+22),rng.choice(["#284c56","#34565e","#416568"] if storm else ["#345e56","#538261","#6e9457"]))
    im.save(dest)


PACKAGES = {
    "Rock": ("Texture2D", "assets/art/tilesets/huangshan_ascent.png"),
    "Road": ("Texture2D", "assets/art/tilesets/hangzhou_courtyard.png"),
    "Tiles": ("TileSet", "assets/tilesets/hangzhou_courtyard.tres"),
    "People": ("Texture2D", "assets/art/characters/crowds/local_walkers.png"),
    "Bike": ("Texture2D", "assets/art/vehicles/electric_moped.png"),
    "Bubble": ("PackedScene", "scenes/shared/interaction_bubble.tscn"),
    "Shelter": ("PackedScene", "scenes/chapter_05_huangshan/parts/pass_pavilion.tscn"),
    "Traffic": ("PackedScene", "scenes/shared/road_stops/traffic.tscn"),
    "Shower": ("Script", "scripts/chapter_05_huangshan/shower.gd"),
    "Bed": ("AudioStream", "assets/audio/sfx/window_rain.wav"),
    "Peaks": ("Texture2D", "assets/art/backgrounds/storm_peaks.png"),
    "River": ("Texture2D", "assets/art/backgrounds/river_descent.png"),
    "Lesson": ("Script", "scripts/chapter_05_huangshan/pass_pavilion.gd"),
}


def save(path, nodes, shapes=""):
    dest = CHAPTER / (path+".tscn")
    if dest.exists():
        return
    res = "".join(f'[ext_resource type="{typ}" path="res://{file}" id="{key}"]\n'
                  for key,(typ,file) in PACKAGES.items() if f'ExtResource("{key}")' in nodes)
    dest.write_text("[gd_scene format=3]\n\n"+res+shapes+nodes)


def node(name, kind="Node2D", parent=".", x=0, y=0):
    part = f'type="{kind}"' if not kind.startswith("@") else f'instance=ExtResource("{kind[1:]}")'
    attrs = f'parent="{parent}"' if parent else ""
    pos = f'position = Vector2({x}, {y})\n' if x or y else ""
    return f'\n[node name="{name}" {attrs} {part}]\n{pos}'


def sprite(name,x,y,z,texture,region=None,parent="Environment"):
    out = node(name,"Sprite2D",parent,x,y)
    out += f'z_index = {z}\ntexture = ExtResource("{texture}")\n'
    if region:
        u,v,w,h = region
        out += f'offset = Vector2(0, {-h//2})\nregion_enabled = true\nregion_rect = Rect2({u}, {v}, {w}, {h})\n'
    return out


def tiles(name, z, cells, parent="Environment"):
    raw = b'\0\0'+b''.join(struct.pack("<6h",x,y,0,u,v,0) for x,y,u,v in cells)
    return node(name,"TileMapLayer",parent)+f'''z_index = {z}
tile_map_data = PackedByteArray("{base64.b64encode(raw).decode()}")
tile_set = ExtResource("Tiles")
collision_enabled = false
'''


def pavilion():
    s = node("Pavilion",parent="")+node("Environment")
    s += tiles("Stone", -5, [(x,y,0,0) for x in range(3,17) for y in range(5,8)])
    s += tiles("Deck", -4, [(x,5,3,0) for x in range(4,16)])
    for x in [144,496]:
        s += sprite(f'Edge{x}',x,192,-3,"Rock",(288,256,32,64))
    for x in [144,240,400,496]:
        s += sprite(f'Post{x}',x,192,-3,"Road",(128,224,32,96))
    for x in range(112,529,32):
        col = 1 if x==112 else 3 if x==528 else 2
        s += sprite(f'Roof{x}',x,109,-2,"Road",(col*32,224,32,64))
    for x in [121,519]:
        s += sprite(f'Lantern{x}',x,154,-2,"Rock",(64,256,32,64))
    for x in [89,539,590]:
        s += sprite(f'Parked{x}',x,225,-2,"Bike",(64 if x<500 else 192,0,64,72))
        s += "self_modulate = Color(1, 0.76, 0.57, 1)\n"
    s += node("Canopy","ReferenceRect") + """visible = false
offset_left = 100.0
offset_top = 98.0
offset_right = 540.0
offset_bottom = 229.0
"""
    s += node("NPCs")
    for name,x,skin in [("Lan",191,0),("Jun",320,4),("Qiao",450,5)]:
        path = "NPCs/"+name
        s += node(name,parent="NPCs",x=x,y=181)
        s += sprite("Sprite",0,0,-1,"People",(0,skin*384,64,96),path)
        s += "scale = Vector2(0.625, 0.625)\n"
        s += node("InteractionBubble","@Bubble",path,0,-72)
        s += f'kind = "orange"\ndialogue_id = "pass.rider.{name}"\ninteraction_offset = Vector2(0, 100)\n'
    save("parts/pass_pavilion",s)


def location(key, width, shelter_x, rain, walking=False):
    s = node(key,parent="") + f'''texture_filter = 1
metadata/world_width = {width}
metadata/world_height = 416
metadata/native_region = true
metadata/native_click_navigation = true
'''
    if walking:
        s += 'script = ExtResource("Lesson")\n'
    s += node("Environment")
    s += sprite("Sky",1024-shelter_x if walking else width//2,112,-10,"Peaks" if rain else "River")
    cols = width//32
    road = []
    for y in range(6,13):
        for x in range(cols):
            n = rng.randrange(4)
            road.append((x,y,(9 if y in [6,11,12] else 8)-2*n,n))
    s += tiles("ShoulderAndRoad",-9,road)
    s += tiles("CenterLine",-8,[(x,9,13,12) for x in range(0,cols,2)])
    off = 0 if walking else shelter_x
    if not walking:
        if rain:
            for x in [92,430,642,1080,1230]:
                s += sprite(f'Pine{x}',x,212,-7,"Rock",(0,0,224,160))
                s += 'self_modulate = Color(0.71, 0.82, 0.89, 1)\n'
            for x in [128,273,394,572,735,819,1000,1240,1340]:
                s += sprite(f'Crag{x}',x,219,-6,"Rock",(96,160,96,96))
        else:
            for x in [684,1140,1680,1830]:
                s += sprite(f'Willow{x}',x,215,-7,"Road",(96,384,96,128))
            for x in [835,1425]:
                s += sprite(f'Skiff{x}',x,215,-7,"Road",(288,384,128,64))
        for x in range(16,width,32):
            if off <= x < off+640:
                continue
            s += sprite(f'Rail{x}',x,224,-5,"Road",(224,224,32,32))
            if not rain and x%256==16:
                s += sprite(f'Lamp{x}',x,218,-4,"Rock",(416,640,32,64))
    for x in [off+43,off+590]:
        s += sprite(f'Pine{x}',x,192,-6,"Rock",(224,0,128,128))
    for x in range(32,width,96):
        s += sprite(f'Bank{x}',x,400,-4,"Rock",(0,640,64,96))
    s += node("Pavilion","@Shelter",".",off,0)
    if not walking and rain:
        s += node("Traffic","@Traffic")
        s += node("Turnout","Marker2D",".",off+64,305)
    if rain:
        s += node("Rain")+f'''script = ExtResource("Shower")
z_index = -1
'''
        s += node("Sound","AudioStreamPlayer","Rain") + '''stream = ExtResource("Bed")
volume_db = -19.0
autoplay = true
'''
    s += node("Objectives")+node("SpawnPoints")+node("Exits")
    if walking:
        s += sprite("JadeMoped",198,261,-1,"Bike",(192,0,64,72))
    start = 243 if walking or not rain else 64
    goal = off+243 if rain else width-78
    s += node("Arrival","Marker2D","SpawnPoints", start,260)
    s += node("Next","Marker2D","Objectives",goal,260)
    shapes = ""
    for group in ["Collisions","Walkable"]:
        s += node(group)
    boundaries = [("Walkable","Apron",0,0,width,416),("Collisions","North",0,0,width,184 if walking else 224),
                  ("Collisions","South",0,310 if walking else 352,width,106 if walking else 64)]
    if walking:
        boundaries += [("Collisions","West",0,184,120,48),("Collisions","East",512,184,128,48),
                       ("Collisions","Bike",171,251,52,12)]
    for group,name,x,y,w,h in boundaries:
        shapes += f'\n[sub_resource type="RectangleShape2D" id="{name}"]\nsize = Vector2({w}, {h})\n'
        s += node(name,"StaticBody2D",group,x+w//2,y+h//2)
        s += f'collision_layer = {int(group=="Collisions")}\ncollision_mask = 0\n'
        s += node("Shape","CollisionShape2D",group+"/"+name)+f'shape = SubResource("{name}")\n'
    save(key,s,shapes)


if __name__ == "__main__":
    panorama(True)
    panorama(False)
    pavilion()
    location("road_pine_pass",2048,1408,True)
    location("mountain_pavilion",640,1408,True,True)
    location("road_river_descent",1920,0,False)
