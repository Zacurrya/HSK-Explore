#!/usr/bin/env python3
"""Author Line 2 arrival sets and station-native floor layers in the editor.

Outputs are saved .tscn files. No layout runs in the game. Existing actors,
fare equipment and route boards stay in their original scenes and positions.
"""
import base64
from pathlib import Path
import re
import struct

from build_shanghai_metro_architecture import Set, OUT

ROOT = OUT.parent
KIT = "res://assets/tilesets/shanghai_metro_finishes.tres"
FONT = "res://assets/art/ui/fonts/noto_sc.otf"
CAST = "res://assets/art/characters/crowds/residents.png"


def painted_platform(nanjing=False):
    s = Set(196, shrink=1)
    b = s.box
    is_east = nanjing
    name = "EastNanjingLineTwoPlatform" if is_east else "LongyangLineTwoWall"
    palette = (("273e48","39535f","858772","696a59","9f9780","b6af96","546c72","749c63")
               if is_east else ("263644","3a5664","798992","5d6b78","9aa9ad","bac5c7","486a73","83a761"))
    dark, steel, wall, wallshade, face, lite, glass, green = palette
    b("TrackTunnel",320,101,690,224,18,-92,dark)
    b("TrackUpperPerimeter",320,49,675,28,10,-73,steel)
    b("OppositeWallBasalt",320,95,677,82,8,-80,wallshade)
    b("OppositeWallCream",320,80,676,65,8,-74,wall)
    b("GuidewayRecess",320,161,677,28,34,-73,dark)
    b("Canopy",320,8,677,38,70,12,wallshade)
    b("CanopyTrim",320,27,677,4,34,21,wall)
    for i,x in enumerate(range(39,659,109)):
        b(f"LightBay{i}",x,13,94,10,12,32,dark)
        b(f"LightStrip{i}",x,13,86,4,9,38,"dbe1bf" if is_east else "d4e6df")
    for i,x in enumerate((3,318,637) if is_east else (6,326,638)):
        b(f"CladColumn{i}",x,92,20,167,28,33,face)
        b(f"CladColumnGlint{i}",x-6,91,4,160,30,36,lite)
        b(f"ColumnPlinth{i}",x,171,26,12,35,37,wallshade)
    b("ScreenDoorHead",320,58,675,14,11,15,wall)
    b("ScreenDoorHeadInset",320,63,673,3,14,22,face)
    b("UnderGlassRail",320,156,676,18,13,13,steel)
    b("LineColour",320,72,675,5,12,17,green)
    b("PlatformFloorEdge",320,183,675,28,36,40,wallshade)
    b("PlatformEdgeLip",320,174,675,5,17,41,face)
    # These marks describe the local arrangement; one door matches the
    # station's boarding objective and actual car door center at x=542.
    doors = [30,112,195,269,377,460,542,617]
    for i,x in enumerate(doors):
        opened = x==542
        if opened:
            b(f"CarVestibuleBacking{i}",x,121,24,76,2,-26,"253642")
            b(f"CarVestibuleSill{i}",x,158,23,6,4,-21,"b7ad77")
            b(f"VestibuleBar{i}",x-7,126,2,39,5,-19,"899995")
        for side in (-1,1):
            near = x+side*(17 if opened else 7.0)
            b(f"GlazedLeaf{i}_{side}",near,112,15,80,2,-1,glass)
            b(f"DoorPost{i}_{side}",near+side*7.2,112,2.2,90,8,6,face)
            b(f"DoorToe{i}_{side}",near,148,14,9,5,4,steel)
            b(f"DoorStripe{i}_{side}",near,125,14,3,5,3,green)
            b(f"DoorHandle{i}_{side}",near+side*3,127,2.3,12,3,6,lite)
        if not opened:
            b(f"DoorSeal{i}",x,113,2,93,8,4,dark)
        b(f"DoorStatus{i}",x,74,13,4,8,20,"9dbb84" if opened else "634f50")
    for i,(a,c) in enumerate(zip(doors,doors[1:])):
        x = (a+c)/2
        ww = c-a-37
        b(f"FixedGlass{i}",x,112,ww,78,2,-2,glass)
        b(f"GlassTopSheen{i}",x,84,ww-5,6,4,0,steel)
        b(f"GlassBottomRail{i}",x,146,ww,3,8,8,face)
    if is_east:
        # Exit stairs are on the concourse side of this compressed station.
        # This wall interval really occludes the track geometry behind it.
        b("ExitEndWall",567,109,152,165,11,45,"aaa38e")
        b("ExitEndWallPlinth",567,185,154,14,14,50,"827e70")
        def forward(n,x,y,w,h,d,z,colour,pitch=0,roll=0):
            b(n,x,y,w,h,d,z+63,colour,pitch,roll)
        stair_slot(forward,548,"LineTwoExitStairs")
    path=OUT/("east_nanjing_line_two_platform.tscn" if is_east else "longyang_line_two_wall.tscn")
    s.save(name,path)
    txt=path.read_text()
    ext=f'''[ext_resource type="PackedScene" path="res://assets/art/vehicles/rolling_stock/metro_02a01_cab.glb" id="Cab"]
[ext_resource type="PackedScene" path="res://assets/art/vehicles/rolling_stock/metro_02a01_coach.glb" id="Coach"]
'''
    txt=txt.replace("[gd_scene format=3]\n","[gd_scene format=3]\n\n"+ext)
    floats=", ".join(f"{int(glass[i:i+2],16)/255:.5f}" for i in (0,2,4))
    txt=txt.replace(f'albedo_color = Color({floats}, 1)',f'transparency = 1\nalbedo_color = Color({floats}, 0.21)')
    # Keep the train behind the screen-door planes. The exact same reusable
    # GLB instances are visible, individually selectable under LineTwoTrain.
    txt+='''

[node name="LineTwoTrain" type="Node3D" parent="ViewportFrame/Render/Set"]
position = Vector3(-11.424125, -1.925, -1.50)

[node name="Cab" parent="ViewportFrame/Render/Set/LineTwoTrain" instance=ExtResource("Cab")]
scale = Vector3(0.46, 0.74, 0.46)

[node name="Coach" parent="ViewportFrame/Render/Set/LineTwoTrain" instance=ExtResource("Coach")]
position = Vector3(10.865, 0, 0)
scale = Vector3(0.46, 0.74, 0.46)
'''
    path.write_text(txt)


def stair_slot(b,cx,label,descending=False,escalator=False):
    edge="71949a" if escalator else "84908c"
    main="7e9193" if escalator else "a2a7a1"
    b(label+"Void",cx,111,74,141,19,-18,"263843")
    b(label+"FarWall",cx,68,63,40,8,-10,"365059")
    b(label+"FarLight",cx,55,51,3,5,-3,"bdc8ae")
    for i in range(13):
        y=88+i*6
        x=cx-((12-i)*.21 if descending else 0)
        w=47+i*1.2
        z=-8+i*1.6
        b(f"{label}Step{i}",x,y,w,6.5,9,z,main)
        b(f"{label}Nose{i}",x,y+2,w-1,1.5,7,z+2,"414f57")
        if escalator:
            b(f"{label}StepL{i}",x-w/2+3,y,2,5,6,z+3,"c4b779")
            b(f"{label}StepR{i}",x+w/2-3,y,2,5,6,z+3,"c4b779")
    for side in (-1,1):
        x=cx+side*34
        b(f"{label}Jamb{side}",x,105,8,155,19,16,edge)
        b(f"{label}Rail{side}",x-side*6,123,3.3,98,6,21,"adc2c0",roll=side*7)
        b(f"{label}Foot{side}",x-side*2,164,11,29,12,23,"58727c")
    b(label+"SignRail",cx,42,78,21,15,30,"243c49")


def transfers():
    stage=Set(199,transparent=True,width=188,shrink=1)
    b=stage.box
    b("CementCasing",94,101,184,172,24,-49,"566b73")
    b("NewHeader",94,26,185,24,19,29,"5e8656")
    stair_slot(b,51,"Stair")
    stair_slot(b,143,"Escalator",escalator=True)
    b("MiddlePier",98,111,12,163,40,39,"a5b5b8")
    b("YellowSkirting",94,185,180,5,7,38,"bfb27a")
    stage.save("LongyangLineTwoAccess",OUT/"longyang_line_two_access.tscn")


def approach():
    stage=Set(226,shrink=1)
    b=stage.box
    for i,col in enumerate(("475b71","536b80","607d8b","738a94","8c9a9d")):
        b(f"EveningSky{i}",320,20+24*i,680,26,8,-122,col)
    for i,(x,h,w) in enumerate(((28,67,75),(93,93,50),(156,64,74),(216,86,77),
                                 (294,52,65),(449,65,98),(524,85,78),(605,109,62))):
        b(f"NeighbourBuilding{i}",x,151-h/2,w,h,10,-97,"5b6d78" if i%2 else "465c6c")
        for k in range(3):
            for j in range(max(1,int(h/19)-1)):
                b(f"Window{i}_{j}_{k}",x+w*(k/4-.24),143-j*16,8,7,5,-91,
                  ("a9a589","83999d","5f7884")[(i+j+k)%3])
    b("StationSill",320,197,670,69,33,-38,"617780")
    b("BuswayStreetside",320,184,665,28,16,-28,"576971")
    b("CurbEdge",320,203,665,7,23,-17,"9da7a1")
    b("MaglevBuilding",70,102,146,169,32,-24,"5e7985")
    b("MaglevDoorGlass",70,122,103,115,19,-8,"496775")
    for k in range(5):
        x=25+22*k
        b(f"MaglevMullion{k}",x,126,4,107,18,9,"a9c3c4")
        b(f"MaglevWindowReflection{k}",x+7,103,10,20,6,4,"648490")
    b("MaglevHeader",70,68,137,23,23,14,"283e50")
    b("MetroPorch",551,104,165,181,35,-53,"7d8987")
    b("MetroAwning",550,53,170,15,51,11,"91a47e")
    b("MetroHeader",551,65,155,21,36,20,"315547")
    stair_slot(b,553,"StreetDescent",True,True)
    for k,x in enumerate((145,369,468,628)):
        b(f"CanopyColumn{k}",x,118,10,157,29,33,"7a9398")
        b(f"CanopyColumnGlint{k}",x-3,117,4,152,25,40,"a5b7b6")
    b("CanopyCoffers",320,16,692,25,69,38,"425963")
    b("CanopyEdge",320,31,680,6,31,45,"66808a")
    for k,x in enumerate((55,185,315,445,575)):
        b(f"CanopyDownlight{k}",x,36,44,4,12,48,"d2dbbd")
    for k,x in enumerate((155,253,351,448)):
        b(f"GuardPost{k}",x,168,8,24,15,26,"9baba5")
        b(f"GuardPostGlint{k}",x-3,168,3,21,14,30,"c6cec1")
    b("GuardHandrail",301,157,298,3,11,25,"b8c7ba")
    b("GuardMidrail",301,169,298,3,9,23,"768a8e")
    b("WayfindingMap",308,116,42,67,17,23,"253b46")
    b("WayfindingFace",308,110,36,49,13,34,"aec0b0")
    for i,col in enumerate(("8da66b","8d7d9e","b09564","608690")):
        b(f"WayfindingColour{i}",307,96+9*i,26,2,12,45,col)
    stage.save("LongyangMaglevTransferSet",OUT/"longyang_maglev_transfer_set.tscn")


def tile_data(items):
    bytes_ = bytearray(b"\0\0")
    for x,y,ax,ay in items:
        bytes_.extend(struct.pack("<hhhhhh",x,y,0,ax,ay,0))
    return base64.b64encode(bytes_).decode()


def tiles(name, items, y=0):
    align = f"\nposition = Vector2(0, {y})" if y else ""
    return f'''[node name="{name}" type="TileMapLayer" parent="Environment"]{align}
texture_filter = 1
tile_map_data = PackedByteArray("{tile_data(items)}")
tile_set = ExtResource("MetroFloor")
collision_enabled = false

'''


def floor(kind):
    mode, stone_row = {
        "approach": (0,2),"hall": (1,0),"platform": (2,0),
        "east": (3,1),"exit": (4,1),
    }[kind]
    base=[]
    tactile=[]
    marked=[]
    for y in range(5,12):
        for x in range(20):
            c = (x*3+y*2+(x*y)%4+mode)%5
            py = stone_row
            if y==5 and mode in (2,3): py=2
            if y==8 and mode==1 and x in range(11,15): py=3
            if x in (0,19) and y>=6: py=2
            if y==11: py=2 if mode in (0,2,3) else stone_row
            if mode==4 and x in (15,16,17,18) and y==6: py=3
            base.append((x,y,c,py))
    if mode in (2,3):
        # Queue futher from the edge; tactile bars stay entirely behind the
        # walkable foot line. Door marks align with the opening at x=542.
        tactile = [(x,0,0,4) for x in range(20)]
        marked = [(x,0,(3 if x==16 else 4 if x==17 else 0),5) for x in range(20)]
        floors = tiles("MetroPaving",base)+tiles("PlatformThreshold",marked,172)+tiles("PlatformTactile",tactile,196)
    elif mode==0:
        tactile = [(x,8,0,4) for x in range(2,17)]
        tactile += [(17,8,5,4),(17,7,1,4),(17,6,11,4)]
        floors = tiles("MetroPaving",base)+tiles("OutdoorTactile",tactile,0)
    else:
        tactile = [(x,8,0,4) for x in range(1,11)]
        # Reader lane is physically lateral; don't direct a blind traveller
        # straight through the equipment. This short upper branch leads out.
        tactile += [(11,8,5,4),(11,7,3,4),(17,7,5,4),(17,6,11,4)]
        tactile += [(x,7,0,4) for x in range(12,17)]
        floors = tiles("MetroPaving",base)+tiles("ConcourseTactile",tactile,-4)
    return floors


def notice(key,x,y,w,txt,color="#203846",size=12,h=26):
    rgba=", ".join(f"{int(color[i:i+2],16)/255:.4f}" for i in (1,3,5))
    return f'''[node name="{key}Board" type="ColorRect" parent="Environment"]
offset_left = {x}.0
offset_top = {y}.0
offset_right = {x+w}.0
offset_bottom = {y+h}.0
mouse_filter = 2
color = Color({rgba}, 1)

[node name="{key}" type="Label" parent="Environment"]
offset_left = {x}.0
offset_top = {y}.0
offset_right = {x+w}.0
offset_bottom = {y+h}.0
mouse_filter = 2
theme_override_colors/font_color = Color(0.95, 0.94, 0.85, 1)
theme_override_fonts/font = ExtResource("Line2Font")
theme_override_font_sizes/font_size = {size}
text = "{txt}"
horizontal_alignment = 1
vertical_alignment = 1

'''


def marker(name,parent,x,y):
    return f'''[node name="{name}" type="Marker2D" parent="{parent}"]
position = Vector2({x}, {y})

'''


def actor(prefix, room, x, y, skin, end=0):
    attrs = f'''
metadata/crowd_room = "{room}"
metadata/skin_index = {skin}
metadata/pace = 56.0
metadata/route = PackedVector2Array(-44, {y}, 684, {y})
metadata/lane = Vector2(222, 275)''' if end else ""
    return f'''[node name="{prefix}" type="Node2D" parent="NPCs"]
position = Vector2({x}, {y}){attrs}

[node name="Sprite" type="Sprite2D" parent="NPCs/{prefix}"]
position = Vector2(0,-27)
scale = Vector2(0.5625,0.5625)
texture = ExtResource("Line2Crowd")
region_enabled = true
region_rect = Rect2(64, {96*(skin%5)}, 64, 96)

'''


def shell(kind, path, name, arch):
    template = f'''[gd_scene format=4]

[ext_resource type="TileSet" path="{KIT}" id="MetroFloor"]
[ext_resource type="FontFile" path="{FONT}" id="Line2Font"]
[ext_resource type="Texture2D" path="{CAST}" id="Line2Crowd"]
[ext_resource type="PackedScene" path="res://scenes/chapter_01_arrival/parts/{arch}.tscn" id="Architecture"]

[node name="{name}" type="Node2D"]
texture_filter = 1
metadata/native_chunks = PackedStringArray("native_line2_route")
metadata/world_width = 640
metadata/world_height = 360
metadata/walk_top = 213
metadata/scroll_x = false

'''
    for container in ["Environment","NPCs","Collisions","SpawnPoints","Objectives","Exits"]:
        template += f'[node name="{container}" type="Node2D" parent="."]\n\n'
    template += '''[node name="Backdrop" type="ColorRect" parent="Environment"]
offset_right = 640.0
offset_bottom = 360.0
mouse_filter = 2
color = Color(0.20, 0.27, 0.31, 1)

'''
    # On the approach, the curb must stay on top of the dark granite; on a
    # platform the tactile/setback strip is top-most over the platform lip.
    temp_floor=floor(kind)
    if kind=="approach":
        template += temp_floor
    template += '[node name="Architecture" parent="Environment" instance=ExtResource("Architecture")]\n\n'
    if kind!="approach":
        template += temp_floor
    if kind=="approach":
        template += notice("Maglev",13,55,117,"磁浮 · MAGLEV","#2a4353",10)
        template += notice("GroundWayfinding",171,50,281,"龙阳路 · LONGYANG RD   2 / 7  →","#324b51",11)
        template += notice("MetroEntrance",483,54,139,"3 号口  ·  METRO","#36584a",12)
        template += marker("FromMaglev","SpawnPoints",70,243)
        template += marker("Line2Entrance","Exits",553,234)
        template += actor("ApproachWalker","S09-line2-approach",218,261,4,479)
        template += actor("ReadingTransferMap","",310,217,3)
    else:
        template += notice("Station",14,30,230,"南京东路 · EAST NANJING RD","#536968",11)
        template += notice("PlatformDirection",262,30,362,"2 号线 · LINE 2   ← 人民广场 People's Square","#465b53",11)
        template += notice("ExitDirection",494,59,123,"2 号口 · EXIT 2  ↑","#485b50",12)
        template += marker("FromLine2","SpawnPoints",96,241)
        template += marker("ExitHall","Exits",542,234)
        template += actor("EastPlatformWalker","S09-nanjing-platform",321,269,6,530)
        template += actor("WaitingAtEastPlatform","",258,222,2)
    path.write_text(template.rstrip()+"\n")


def replace_original(file, kind):
    path=ROOT/file
    txt=path.read_text()
    if 'name="MetroPaving"' in txt:
        # Refresh only our paint layers; preserve all editor-placed actors,
        # readers, signs and markers in the full scene.
        pattern = r'\[node name="(?:MetroPaving|PlatformThreshold|PlatformTactile|ConcourseTactile)"[^\n]*\n.*?\n\n'
        hits = list(re.finditer(pattern,txt,flags=re.S))
        assert hits
        path.write_text((txt[:hits[0].start()] + floor(kind) + txt[hits[-1].end():]).rstrip()+"\n")
        return
    txt,n=re.subn(r'\[node name="AirportFloor" type="TileMapLayer"[^\n]*\n.*?(?=\[node)',"",txt,count=1,flags=re.S)
    assert n==1,(file,n)
    ext=f'[ext_resource type="TileSet" path="{KIT}" id="MetroFloor"]\n[ext_resource type="FontFile" path="{FONT}" id="Line2Font"]\n'
    txt=re.sub(r'^\[ext_resource type="TileSet"[^\n]*\n',ext,txt,count=1,flags=re.M)
    if kind=="platform":
        anchor='[node name="Architecture" parent="Environment" instance=ExtResource("Architecture")]\n\n'
    else:
        anchor=re.search(r'\[node name="MetroArchitecture"[^\n]*\n\n',txt)[0]
    txt=txt.replace(anchor,(anchor+floor(kind)) if kind=="platform" else (floor(kind)+anchor),1)
    txt=txt.replace('"airport_floor", ', '"metro_paving", ')
    if kind=="hall":
        anchor='[ext_resource type="PackedScene" path="res://scenes/shared/station_ticket_kiosk.tscn" id="TicketMachineModel"]\n'
        txt=txt.replace(anchor,anchor+'[ext_resource type="PackedScene" path="res://scenes/chapter_01_arrival/parts/longyang_line_two_access.tscn" id="PlatformAccess"]\n')
        txt += '''\n[node name="PlatformAccess" parent="Environment" instance=ExtResource("PlatformAccess")]
position = Vector2(456,12)

'''+notice("StairSign",465,42,78,"楼梯 STAIRS","#3e6558",9)+notice("EscalatorSign",558,42,78,"扶梯 ESCALATOR","#3e6558",9)
        txt+=marker("Stairs","Exits",508,234)+marker("Escalator","Exits",598,234)
    elif kind=="platform":
        txt=txt.replace("2  •  LONGYANG ROAD","2 · 龙阳路 LONGYANG RD")
        txt=txt.replace("WESTBOUND  →  EAST NANJING ROAD","西行 WESTBOUND · 人民广场 PEOPLE’S SQUARE")
        txt=txt.replace("BOARDING AREA","上车 · BOARD HERE")
        txt+=marker("FromEscalator","SpawnPoints",129,247)
    elif kind=="exit":
        txt=txt.replace('text = "出口  /  EXIT"','text = "2 号口 · EXIT 2"').replace('text = "出口 / EXIT"','text = "2 号口 · EXIT 2"')
        txt+=notice("PedestrianWayfinding",472,64,159,"南京路步行街  ·  PEDESTRIAN ST.","#465d53",8,22)
        txt+=marker("ToStreet","Exits",548,234)+marker("FromPlatform","SpawnPoints",120,234)
    path.write_text(txt.rstrip()+"\n")


if __name__=="__main__":
    painted_platform(False)
    painted_platform(True)
    transfers()
    approach()
    shell("approach",ROOT/"longyang_maglev_transfer.tscn","LongyangMaglevTransfer","longyang_maglev_transfer_set")
    shell("east",ROOT/"east_nanjing_line2_arrival.tscn","EastNanjingLineTwoArrival","east_nanjing_line_two_platform")
    for name,kind in (("longyang_road_platform.tscn","hall"),
                      ("longyang_line2_boarding.tscn","platform"),
                      ("east_nanjing_road_exit.tscn","exit")):
        replace_original(name,kind)
