"""Explicit one-time native tile/scenery migration, preserving all authored routes."""
import base64
import re
import struct
from pathlib import Path

DIR=Path(__file__).resolve().parents[1]/"scenes/chapter_07_wuhan"
TOWER=DIR/"yellow_crane_approach.tscn"
SUMMIT=DIR/"yellow_crane_floor_05.tscn"

def layer(text,label,change):
    a=text.index(f'[node name="{label}"')
    m=re.search(r'PackedByteArray\("(.*?)"\)',text[a:])
    i,j=m.span(1)
    b=base64.b64decode(m[1])
    cells={(x,y):(u,v) for x,y,_,u,v,_ in struct.iter_unpack('<6h',b[2:])}
    change(cells)
    result=b[:2]+b''.join(struct.pack('<6h',x,y,0,u,v,0) for (x,y),(u,v) in sorted(cells.items(),key=lambda c:(c[0][1],c[0][0])))
    return text[:a+i]+base64.b64encode(result).decode()+text[a+j:]

def sprite(label,key,at,region=None):
    x,y=at
    b=f'''[node name="{label}" type="Sprite2D" parent="Environment"]
position = Vector2({x}, {y})
texture = ExtResource("{key}")
centered = false
'''
    if region:
        b+='region_enabled = true\nregion_rect = Rect2('+', '.join(map(str,region))+')\n'
    return b+'\n'

def section(text,label,update):
    a=text.index(f'[node name="{label}"')
    n=text.find('\n[node ',a+6)
    b=len(text) if n<0 else n
    return text[:a]+update(text[a:b])+text[b:]

def approach():
    text=TOWER.read_text()
    if 'id="SnakeHillView"' in text:return
    a=text.index('[sub_resource')
    text=text[:a]+'''[ext_resource type="Texture2D" path="res://assets/art/backgrounds/snake_hill_yangtze.png" id="SnakeHillView"]
[ext_resource type="Texture2D" path="res://assets/art/props/snake_hill_natural.png" id="HillProps"]

'''+text[a:]
    a=text.index('[node name="Floor2"')
    text=text[:a]+sprite("YangtzeAndWoodedRidge","SnakeHillView",(0,0))+text[a:]
    def paving(c):
        for x,y in list(c):
            n=(x+3*y+x*y)%2
            if y<=2: del c[x,y];continue
            if (20<=x<=27 and y in range(6,10)) or (13<=x<=18 and y in range(3,19)): c[x,y]=(8+n,0)
            elif 2<=x<=29 and y in (3,4,5,6,7,8,12,13,14,19,20): c[x,y]=(14+n,0)
            elif 5<=x<=9 and 9<=y<=18: c[x,y]=(10+n,0)
            else:c[x,y]=(0+n,0)
        # Fill every unwalkable reveal as ground, never as a dark void.
        for y in range(3,24):
            for x in range(32):
                c.setdefault((x,y),(2+(x+y)%2,0))
        # Put stone under the model's physical plinth, not an arbitrary patch of turf.
        for x in range(21,28):
            for y in range(7,9):c[x,y]=(8+(y+x)%2,0)
    def retaining(c):
        for key in list(c):
            x,y=key
            if y<=2:del c[key];continue
            if 20<=x<=28 and 6<=y<=10:del c[key];continue
            if x in (0,1,30,31) or y>19:
                c[key]=(2+(x+y)%2,0);continue
            c[key]=(12+int((x+y)%5==0),2) if y in (5,9,14,17,18) else (2+(x+y)%2,0)
    def trim(c):
        for x,y in list(c):
            if y<=3 or (20<=x<=28 and 6<=y<=10):del c[x,y]
        for y in (8,9):
            for x in range(13,18):
                c[x,y]=((0 if x==13 else 2 if x==17 else 1),3)
        for x in range(3,29):
            c.pop((x,3),None)
    text=layer(text,'WuhanPaving',paving)
    text=layer(text,'WuhanRoofsAndFacades',retaining)
    text=layer(text,'WuhanStepsAndVerge',trim)
    # Keep old editor artifacts but hide them, including the small disconnected stairs caption.
    for item in ('SnakeHillGate','EastCourtyardCanopy','RidgeCaption','NextSign'):
        text=section(text,item,lambda node:node.replace('\n','\nvisible = false\n',1))
    text=section(text,'LiveYellowCraneTower',lambda node:node.replace('Vector2(600, -6)','Vector2(488, -7)'))
    a=text.index('[node name="LiveYellowCraneTower"')
    plantings=[
        (34,34,0),(95,28,1),(151,27,2),(294,34,0),(364,32,1),(444,24,0),
        (922,26,1),(959,33,2),(4,150,0),(2,270,2),(11,407,1),(13,520,0),
        (962,154,0),(957,271,1),(956,430,2),(962,516,0),
        (292,337,1),(348,322,0),(643,337,2),(677,345,0),(445,456,2),
        (362,509,1),(642,498,2),(674,507,0),(924,622,1),(15,651,0),(196,654,2),(582,653,1)]
    railing=''.join(sprite(f"ApproachStoneRailing{x//64:02}","HillProps",(x,54),(0 if x in (0, 960) else 64,96,64,48)) for x in range(0,1024,64) if x not in range(768,961))
    stage=railing+''.join(sprite(f"TerraceTree{k:02}","HillProps",(x,y),(variant*64,0,64,96)) for k,(x,y,variant) in enumerate(plantings))
    text=text[:a]+stage+text[a:]
    text=text.replace('metadata/wuhan_art_v4 = true','metadata/wuhan_art_v4 = true\nmetadata/snake_hill_landscape_v2 = true',1)
    TOWER.write_text(text)

def summit():
    text=SUMMIT.read_text()
    if 'id="LookoutLandscape"' in text:return
    a=text.index('[sub_resource')
    text=text[:a]+'''[ext_resource type="Texture2D" path="res://assets/art/backgrounds/yellow_crane_overlook.png" id="LookoutLandscape"]
[ext_resource type="Texture2D" path="res://assets/art/props/snake_hill_natural.png" id="HillProps"]
[ext_resource type="Texture2D" path="res://assets/art/props/yellow_crane_terrace_medallion.png" id="CraneMedallion"]

'''+text[a:]
    text=section(text,'YangtzeOverlook',lambda node: re.sub(r'texture = .*','texture = ExtResource("LookoutLandscape")',node).replace('Vector2(64, 0)','Vector2(0, 0)').replace('Rect2(0, 0, 640, 64)','Rect2(0, 56, 896, 72)'))
    # A central warm-stone terrace with a darker peripheral band; no collision changes.
    def terrace(c):
        for x,y in list(c):
            n=(x+3*y+x*y)%2
            c[x,y]=((8 if 5<=x<=18 and 2<=y<=6 else 14 if 3<=x<=20 and y>=8 else 10)+n,0)
    text=layer(text,'WuhanPaving',terrace)
    a=text.index('[node name="NPCs"')
    rail=''.join(sprite(f"SummitBalustrade{x//64:02}","HillProps",(x,34),(0 if x==0 else 128 if x==832 else 64,96,64,48)) for x in range(0,896,64))
    text=text[:a]+rail+sprite("InlaidCraneFlight","CraneMedallion",(304,113))+text[a:]
    SUMMIT.write_text(text)

approach()
summit()
