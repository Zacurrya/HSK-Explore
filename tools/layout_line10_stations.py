#!/usr/bin/env python3
"""Save Line 10 layout layers from editor-time geometry, native tiles and signs.

Run once on the original location files. A location that already has a
LineTenShell is left untouched, so rerunning never overwrites hand edits.
"""
from pathlib import Path
import base64
import json
import re
import struct

ROOT=Path(__file__).resolve().parents[1]
SCENES=ROOT/"scenes/chapter_02_shanghai"
PART="res://scenes/chapter_02_shanghai/parts/"
FINISH="res://assets/tilesets/shanghai_metro_finishes.tres"
FONT="res://assets/art/ui/fonts/noto_sc.otf"
FLOOR_ROWS={
    "day_nanjing_transfer":(640,0,"transfer"),
    "line_10_concourse":(640,1,"concourse"),
    "line_10_platform":(640,0,"boarding"),
    "line_10_exit":(640,1,"exit"),
    "day_transfer":(1024,3,"rail"),
    "day_yuyuan_arrival_platform":(640,1,"arrival"),
    "day_hongqiao_arrival_platform":(640,0,"arrival"),
}
PLATES={
  "day_nanjing_transfer":"nanjing_interchange",
  "line_10_concourse":"nanjing_hall",
  "line_10_exit":"yuyuan_exit_wall",
  "line_10_platform":"nanjing_platform_wall",
  "day_transfer":"hongqiao_b1_wall",
  "day_yuyuan_arrival_platform":"yuyuan_platform_wall",
  "day_hongqiao_arrival_platform":"hongqiao_platform_wall",
}

WARM=(0.98,0.93,0.82)
PLUM=(0.86,0.77,0.94)
COOL=(0.79,0.91,0.92)


def fmt(c):
    return "Color("+", ".join(map(str,c))+", 1)"


def label(name,text,x,y,w=160,h=16,sz=12,color=WARM,left=False):
    return f'''[node name="{name}" type="Label" parent="Environment"]
offset_left = {x-w/2:.1f}
offset_top = {float(y):.1f}
offset_right = {x+w/2:.1f}
offset_bottom = {float(y+h):.1f}
mouse_filter = 2
theme_override_fonts/font = ExtResource("L10Font")
theme_override_font_sizes/font_size = {sz}
theme_override_colors/font_color = {fmt(color)}
theme_override_colors/font_outline_color = Color(0.07, 0.11, 0.13, 1)
theme_override_constants/outline_size = 2
horizontal_alignment = {0 if left else 1}
vertical_alignment = 1
text = {json.dumps(text,ensure_ascii=False)}

'''


def layer(name,cells, nudge=0):
    # TileMapLayer packed cell format: u16 version; then position, source,
    # atlas coords and alternative as six 16-bit values per cell.
    cells=sorted(set(cells),key=lambda c:(c[1],c[0]))
    blob=b"\x00\x00"+b"".join(struct.pack("<6h",x,y,0,u,v,0) for x,y,u,v in cells)
    return f'''[node name="{name}" type="TileMapLayer" parent="Environment"]
texture_filter = 1
tile_set = ExtResource("MetroFinishes")
position = Vector2(0, {nudge})
tile_map_data = PackedByteArray("{base64.b64encode(blob).decode()}")

'''


def paving(name):
    width,stone,phase=FLOOR_ROWS[name]
    rows=[]
    for y in range(6,12):
        for x in range(width//32):
            mat=stone
            if phase=="rail":
                mat=0 if x<14 else 3
            elif phase in ["exit","concourse"] and y>=10:
                mat=3
            pattern=1+(x*37+y*11+(x*y)%12)%4
            if phase=="rail" and x in [18,23,31]:
                pattern=6
            elif phase=="transfer" and x in [4,15]:
                pattern=6
            elif phase=="boarding" and y==6:
                mat=2
            rows.append((x,y,pattern,mat))
    tactile=[]
    cues=[]
    setback=[]
    accent=[]
    if phase in ["boarding","arrival"]:
        # Glass is at the back; the real stand-back rail and door markings
        # are behind the primary 2D walking corridor, never collision cells.
        off=14 if phase=="boarding" else 2
        for x in range(width//32):
            setback.append((x,6,3 if x==off else 1 if x==0 else 2 if x==width//32-1 else 0,5))
        cues.extend(((off,7,8,5),(off,8,4,5)))
        tactile=[(x,9,0,4) for x in range(2,width//32-2)]
    elif phase=="transfer":
        tactile=[(x,8,0,4) for x in range(2,18)]
        tactile.extend(((17,8,5,4),(17,7,11,4)))
        accent=[(x,10,0,6) for x in range(1,19)]
    elif phase in ["exit","rail","concourse"]:
        tactile=[(x,8,0,4) for x in range(1,width//32-1)]
        tactile.extend(((12,7,11,4),(14,7,11,4)))
        if phase=="rail":
            for x in (16,21,26):
                cues.append((x,9,8,5))
            accent=[(x,10,0,6) for x in range(15,29)]
        if phase=="concourse":
            cues.append((16,7,8,5))
    out=layer("StationFloor",rows)
    if setback: out+=layer("PlatformSetback",setback,23)
    if tactile: out+=layer("TactileGuide",tactile)
    if cues: out+=layer("PlatformAndLaneMarkings",cues)
    if accent: out+=layer("InlaidWayfindingBorder",accent)
    return out


def signage(name):
    if name=="day_nanjing_transfer":
        return (label("FromLineTwo","LINE 2",71,48,98,color=COOL)
                +label("TransferGuide","PAID TRANSFER  /  LINE 10 →",324,48,232,color=PLUM)
                +label("Branch","LINE 10 ↓",552,40,102,color=PLUM)
                +label("StreetReliefCaption","Nanjing Road streetscape",352,171,190,12,9))
    if name=="line_10_concourse":
        return (label("StationName","EAST NANJING ROAD",325,35,252,20,15)
                +label("EntrancePlate","STREET",71,46,103)
                +label("TicketsPlate","TICKETS",237,77,103)
                +label("FarePlate","TICKET GATE",425,63,109,16,11)
                +label("DownPlate","LINE 10 ↓",563,46,103,16,12,PLUM)
                +label("GuideCaption","LINE 2  •  LINE 10",312,147,103,14,8,PLUM))
    if name=="line_10_platform":
        return (label("StationName","10   EAST NANJING ROAD",318,80,215,18,14)
                +label("PlatformDirection","Yuyuan Garden  →  Hongqiao Railway Station",319,115,293,17,11,PLUM)
                +label("DoorNumber","BOARD HERE",448,42,90,16,10)
                +label("InboundAccess","FROM CONCOURSE",66,74,107,16,9,COOL))
    if name=="line_10_exit":
        return (label("StationName","10    YUYUAN GARDEN",236,65,182,16,13,PLUM)
                +label("FarePlate","TAP OUT",427,69,116,16,12)
                +label("StreetExit","3   Fuyou Road  ↑",558,34,119,16,12)
                +label("ApproachPlate","FROM PLATFORM",68,62,105,16,9,COOL))
    if name=="day_transfer":
        return (label("ArrivalPlate","FROM LINE 10",80,44,104,16,11,PLUM)
                +label("ReaderPlate","METRO EXIT",430,146,115,16,11,COOL)
                +label("RailStation","HONGQIAO  •  B1",597,43,149,16,12)
                +label("DepartureSign","2F   RAIL DEPARTURES ↑",793,38,177,16,11)
                +label("PublicSide","Railway ticketing and departures →",803,216,242,17,11,COOL))
    if name=="day_yuyuan_arrival_platform":
        return (label("StationName","10    YUYUAN GARDEN",298,85,219,16,13,PLUM)
                +label("StairWayfinding","CONCOURSE ↑",548,42,124,16,11)
                +label("Exit3Wayfinding","Exit 3  •  Fuyou Road",548,209,156,16,11))
    return (label("StationName","10    HONGQIAO RAILWAY STATION",300,81,237,17,12,PLUM)
            +label("StairWayfinding","B1  •  METRO EXIT ↑",542,38,127,16,10)
            +label("RailwayWayfinding","Rail departures upstairs",541,207,154,16,10,COOL))


def ext(name):
    return f'''[ext_resource type="PackedScene" path="{PART}line10_{PLATES[name]}.tscn" id="LineTenShell"]
[ext_resource type="TileSet" path="{FINISH}" id="MetroFinishes"]
[ext_resource type="FontFile" path="{FONT}" id="L10Font"]

'''


def native_backdrop(name):
    return paving(name)+'''[node name="LineTenShell" parent="Environment" instance=ExtResource("LineTenShell")]

'''+signage(name)


def upgrade(name):
    p=SCENES/(name+".tscn")
    t=p.read_text()
    if "id=\"LineTenShell\"" in t:
        return
    if name=="day_nanjing_transfer":
        keep=set()
    elif name=="line_10_concourse":
        keep={"Machine","Reader"}
    elif name=="line_10_exit":
        keep={"Reader"}
    elif name=="day_transfer":
        keep={"Reader","DepartureHeading","TrainNumber","Destination","Departure","Gate"}
    else:
        keep=set()
    sections=re.split(r"(?=^\[)",t,flags=re.M)
    out=[]
    inserted=False
    for s in sections:
        m=re.match(r'\[node name="([^"]+)"[^\n]*parent="(Environment[^"]*)"',s)
        if m:
            key=m[2].split("/")[1] if "/" in m[2] else m[1]
            bare=re.sub(r'_\d+$','',key)
            if bare not in keep:
                continue
        if '[node name="Environment" type="Node2D" parent="."' in s:
            out.extend((s,native_backdrop(name)))
            inserted=True
        else:
            out.append(s)
    assert inserted,name
    # Replace the obsolete decorative references, not geometries consumed by
    # player or quest scripts. Fare gate and ticket-machine subtrees survive.
    joined="".join(out)
    joined=joined[:joined.index("[ext_resource")]+ext(name)+joined[joined.index("[ext_resource"):]
    for _ in range(3):
        used=set(re.findall(r'SubResource\("([^"]+)"\)',joined))
        joined=re.sub(r'\[sub_resource [^\n]* id="([^"]+)"\]\n[^[]*',lambda m:m[0] if m[1] in used else "",joined)
    used=set(re.findall(r'ExtResource\("([^"]+)"\)',joined))
    joined=re.sub(r'^\[ext_resource [^\n]* id="([^"]+)"\]\n',lambda m:m[0] if m[1] in used else "",joined,flags=re.M)
    joined=re.sub(r'load_steps=\d+ ', '',joined,count=1)
    # Set all decorative screens non-interactive; the saved gate nodes above
    # still own every authored tap, pad, lane and marker.
    p.write_text(joined)


def arrival_platform(name, stage, next_id):
    p=SCENES/(name+".tscn")
    if p.exists():
        return
    t='[gd_scene format=3]\n\n'+ext(name)+'''[node name="Line10ArrivalPlatform" type="Node2D"]
texture_filter = 1
metadata/native_chunks = PackedStringArray("airport_floor","native_metro","shanghai_native")
metadata/world_origin_x = 0
metadata/world_width = 640
metadata/world_height = 360
metadata/scroll_x = false
metadata/native_click_navigation = true
metadata/transit_v1 = true

[node name="Environment" type="Node2D" parent="."]

'''+native_backdrop(name)+f'''[node name="NPCs" type="Node2D" parent="."]

[node name="SpawnPoints" type="Node2D" parent="."]

[node name="{stage}" type="Marker2D" parent="SpawnPoints"]
position = Vector2(77, 248)

[node name="Objectives" type="Node2D" parent="."]

[node name="{stage}" type="Marker2D" parent="Objectives"]
position = Vector2(548, 231)

[node name="Exits" type="Node2D" parent="."]

[node name="{stage}_{next_id}" type="Marker2D" parent="Exits"]
position = Vector2(548, 231)

[node name="Collisions" type="Node2D" parent="."]
'''
    p.write_text(t)


if __name__=="__main__":
    for loc in ("day_nanjing_transfer","line_10_concourse","line_10_platform","line_10_exit","day_transfer"):
        upgrade(loc)
    arrival_platform("day_yuyuan_arrival_platform","yuyuan_arrival_platform","yu_reader")
    arrival_platform("day_hongqiao_arrival_platform","hongqiao_arrival_platform","rail_reader")
