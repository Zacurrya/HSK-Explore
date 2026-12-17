"""One-time editor migration from the original kiln draft. Walkable nodes stay intact."""
import base64
import re
from pathlib import Path
from struct import pack

ROOT=Path(__file__).resolve().parents[1]
SCENE=ROOT/"scenes/chapter_06_jingdezhen/kiln_courtyard.tscn"
ATLAS="res://assets/tilesets/jingdezhen_market.tres"
MODEL="res://scenes/chapter_06_jingdezhen/parts/kiln_courtyard_live_models.tscn"
text=SCENE.read_text()
if "KilnModelLayer" in text:
    raise SystemExit("Keeping the native kiln courtyard; migration only runs on the original draft.")

def paint(src):
    data=b"\0\0"+b"".join(pack("<6h",x,y,0,u,v,0) for (x,y),(u,v) in sorted(src.items(),key=lambda cell:(cell[0][1],cell[0][0])))
    return base64.b64encode(data).decode()

def layer(name,cells):
    return f'''[node name="{name}" type="TileMapLayer" parent="Environment"]
tile_map_data = PackedByteArray("{paint(cells)}")
tile_set = ExtResource("CourtyardTileSet")
collision_enabled = false

'''

text=re.sub(r"load_steps=(\d+)",lambda m:f"load_steps={int(m[1])+4}",text,count=1)
idx=text.index("[sub_resource")
text=text[:idx]+f'''[ext_resource type="TileSet" path="{ATLAS}" id="CourtyardTileSet"]
[ext_resource type="PackedScene" path="{MODEL}" id="KilnModelLayer"]
[ext_resource type="Texture2D" path="res://assets/art/props/jingdezhen/kiln_yard_ridge.png" id="KilnYardRidge"]
[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="KilnLabels"]

'''+text[idx:]
text=re.sub(r'(\[node name="(?:Ground|Floor\d+|Fixture\d+|Zone\d+|LocationLabel|PreviousSign)" type="(?:ColorRect|Label)" parent="Environment"\]\n)',r'\1visible = false\n',text)
attempted={}
for node in re.split(r'(?=\[node)',text):
    m=re.search(r'name="(Floor\d+)" type="ColorRect" parent="Environment"',node)
    if not m:continue
    vals={k:round(float(v)/32) for k,v in re.findall(r'offset_(top|right|bottom|left) = ([\d.]+)',node)}
    for y in range(vals.get("top",0),vals["bottom"]):
        for x in range(vals.get("left",0),vals["right"]):
            attempted[x,y]=m[1]
assert len(attempted)>300,"expected original retained walk guides"
floor={}
edges={}
detail={}
fixtures={(4,5,2,3),(26,5,2,3),(9,8,3,2),(20,8,3,4),(11,17,3,2)}
def isblock(x,y):
    return any(a<=x<a+w and b<=y<b+h for a,b,w,h in fixtures)
for y in range(24):
    for x in range(32):
        p=(x,y)
        v=(x+3*y+x*y)%4
        if y<=1: continue
        if y==2: floor[p]=(4+int(x%5==0),0);continue
        if p not in attempted and not isblock(x,y):
            floor[p]=(4,3) if x in [0,1,30,31] or y>=21 else (v,1)
        elif isblock(x,y):
            floor[p]=(v,1 if 20<=x<23 and y<12 else 3)
        elif (y in range(3,5)) or (y in range(19,21)):
            floor[p]=(v,4)
        elif x in range(13,20) and y in range(8,15):
            floor[p]=(v,0)
        elif 22<=x<=28 and 12<=y<=18:
            floor[p]=(v,2)
        else:
            floor[p]=(v,3)
        # Never imply a railing across a walk route: only outline the blocked exhibits.
        if isblock(x,y):
            bits={side for side,(dx,dy) in {"N":(0,-1),"E":(1,0),"S":(0,1),"W":(-1,0)}.items() if not isblock(x+dx,y+dy)}
            if len(bits)==1:
                edges[p]=({"N":0,"E":1,"S":2,"W":3}[next(iter(bits))],6)
            if len(bits)==2:
                at={frozenset("NW"):4,frozenset("NE"):5,frozenset("SE"):6,frozenset("SW"):7}.get(frozenset(bits))
                if at is not None: edges[p]=(at,6)
        if (x,y) in [(6,3),(25,3),(12,20),(20,20)]:
            detail[p]=(6,2)
        if (y in (12,16) and 16<=x<=20) or (y==9 and 14<=x<=17):
            detail[p]=(4,2)
        if (x in (2,29) and y in (10,11,15,16,17,18)):
            detail[p]=(5,2)
cover='''[node name="RidgeBackplate" type="Sprite2D" parent="Environment"]
texture = ExtResource("KilnYardRidge")
centered = false

'''
cover+=layer("KilnCourtyardPaving",floor)+layer("ExhibitBasesAndKerbs",edges)+layer("StoneThresholdsAndDrainage",detail)
cover+='''[node name="NativeKilnExhibits" parent="Environment" instance=ExtResource("KilnModelLayer")]

'''
for name,caption,x,y in [
        ("KilnExhibitPlaque","MING GOURD KILN",615,386),
        ("WorkshopShelterPlaque","KILN HOUSE",473,99),
        ("ReturnPlaque","LUNCH SHOP",72,644),
    ]:
    cover+=f'''[node name="{name}" type="Label" parent="Environment"]
offset_left = {x}.0
offset_top = {y}.0
mouse_filter = 2
theme_override_fonts/font = ExtResource("KilnLabels")
theme_override_font_sizes/font_size = 11
theme_override_colors/font_color = Color(0.95,0.91,0.82,1)
theme_override_colors/font_outline_color = Color(0.25,0.18,0.16,1)
theme_override_constants/outline_size = 3
text = "{caption}"

'''
idx=text.index('[node name="Ground"')
text=text[:idx]+cover+text[idx:]
text=text.replace("metadata/greybox = true","metadata/greybox = true\nmetadata/kiln_courtyard_live_art = true",1)
SCENE.write_text(text.rstrip()+"\n")
