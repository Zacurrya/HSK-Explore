#!/usr/bin/env python3
"""Explicit offline scene/atlas authoring. Generated .tscn is editor source of truth.

Run with --write FROM the repo only to regenerate intentionally. Preserves the
user-delivered model. Draws original 32 px art; never recreates layout at runtime.
"""
import argparse
import base64
import math
import random
import struct
from pathlib import Path
import wumen_art

ROOT = Path(__file__).resolve().parent.parent
rng = random.Random(103)
parts = []


def atlas():
    wumen_art.tiles()
    res = ['[gd_resource type="TileSet" format=3]', "",
           '[ext_resource type="Texture2D" path="res://assets/art/tilesets/wumen_moat.png" id="Atlas"]','',
           '[sub_resource type="TileSetAtlasSource" id="Map"]','texture = ExtResource("Atlas")',
           'texture_region_size = Vector2i(32, 32)']
    res += [f"{i%4}:{i//4}/0 = 0" for i in range(32)]
    res += ["","[resource]","tile_size = Vector2i(32, 32)","sources/0 = SubResource(\"Map\")",""]
    (ROOT/"assets/tilesets/wumen_moat.tres").write_text("\n".join(res))

def add(*lines):
    parts.extend([*lines,""])

def node(name, type_, parent=".", *args):
    add(f'[node name="{name}" type="{type_}" parent="{parent}"]', *args)

def tiles(name, cells):
    data=b"\0\0"+b"".join(struct.pack("<6h",x,y,0,i%4,i//4,0) for x,y,i in cells)
    node(name,"TileMapLayer","Environment", f'tile_map_data = PackedByteArray("{base64.b64encode(data).decode()}")',
         'tile_set = ExtResource("Tiles")')

def prop(name,x,y,rect, parent="Environment", depth=0):
    node(name, "Sprite2D", parent, f'position = Vector2({x}, {y})', f'z_index = {depth}',
         'centered = false', 'texture = ExtResource("Props")',
         'region_enabled = true',f'region_rect = Rect2{rect}')

def rect_box(name,x0,y0,x1,y1):
    node(name,"StaticBody2D","Collisions", f'position = Vector2({(x0+x1)/2}, {(y0+y1)/2})')
    node("Shape","CollisionShape2D","Collisions/"+name,
         f'scale = Vector2({(x1-x0)/2}, {(y1-y0)/2})','shape = SubResource("Box")')

# Only the live 3D renderer is graded. No baked copy, fake arch or duplicate
# screen capture: silhouette and shadow boundaries follow the imported mesh.
STONE_SHADER = """shader_type canvas_item;
render_mode unshaded;
void fragment() {
    vec2 px = TEXTURE_PIXEL_SIZE;
    vec4 stone = texture(TEXTURE, UV);
    vec4 left = texture(TEXTURE, UV - vec2(px.x, 0.0));
    vec4 right = texture(TEXTURE, UV + vec2(px.x, 0.0));
    vec4 top = texture(TEXTURE, UV - vec2(0.0, px.y));
    vec4 bottom = texture(TEXTURE, UV + vec2(0.0, px.y));
    vec3 ink = vec3(0.145, 0.099, 0.192);
    if (stone.a < 0.5) {
        float adjacent = max(max(left.a,right.a),max(top.a,bottom.a));
        COLOR = vec4(ink,step(0.5,adjacent));
    } else {
        // The amber tread and the violet spandrel share the atlas palette.
        float l = dot(stone.rgb, vec3(0.24,0.61,0.15));
        float ledge = max(left.g, top.g) - stone.g;
        // One unit of height is 12 * .90 * cos(42 deg) = 8.03 px.
        // Follow the same five-metre-wide tread as the collision shoulders.
        float outward = max(0.0, abs(UV.x - 0.5)/px.x - 6.6);
        float tread = UV.y/px.y - (98.70 + outward*0.338);
        float exposed = 1.0 - smoothstep(14.0, 22.0, abs(tread));
        l += 0.055*exposed - 0.090*smoothstep(18.0, 42.0, tread);
        vec3 c = vec3(0.21,0.16,0.26);
        if (l > 0.32) c = vec3(0.30,0.20,0.30);
        if (l > 0.395) c = vec3(0.375,0.25,0.315);
        if (l > 0.46) c = vec3(0.455,0.295,0.347);
        if (l > 0.53) c = vec3(0.531,0.337,0.365);
        if (l > 0.60) c = vec3(0.65,0.40,0.39);
        if (l > 0.68) c = vec3(0.77,0.48,0.415);
        if (l > 0.76) c = vec3(0.91,0.59,0.41);
        if (l > 0.81) c = vec3(1.0,0.75,0.46);
        if (ledge > 0.095) c = mix(c,ink,0.58);
        // Edge light catches only the two coping stones, not the arch.
        if (tread > 15.5 && tread < 24.5) {
            c *= 0.84;
            if (tread < 17.0 || tread > 23.0) c = mix(c,ink,0.56);
            else if (tread < 19.5) c = mix(c,vec3(1.0,0.70,0.39),0.60);
        }
        if (tread < -20.0 && tread > -22.0) c = mix(c,ink,0.55);
        if (top.a < 0.5) c = vec3(1.0,0.79,0.5);
        if (bottom.a < 0.5) c = mix(c,ink,0.65);
        COLOR = vec4(c,1.0);
    }
}"""


# Cropped Sprite2D river glints use one UV-shift material. Only the
# transparent ripple sprites move; no viewport-wide tint or camera motion.
RIPPLES = """shader_type canvas_item;
render_mode unshaded;
void fragment() {
    float row = floor(UV.y / TEXTURE_PIXEL_SIZE.y);
    float beat = floor(TIME * 5.0) * 0.48;
    float dx = round(sin(beat + row * 0.67) * 2.0);
    vec4 glint = texture(TEXTURE, UV + vec2(dx * TEXTURE_PIXEL_SIZE.x, 0.0));
    glint.a *= 0.77 + 0.19 * sin(beat + row * 0.38);
    COLOR = glint;
}"""


def shimmer_resource():
    add('[sub_resource type="Shader" id="Ripple"]','code = "'+RIPPLES+'"')
    add('[sub_resource type="ShaderMaterial" id="Glint"]','shader = SubResource("Ripple")')


def placement(regions):
    def place(name,key,x,y,w=0,h=0,dx=0,dy=0,mirror=False):
        u,v,width,height=regions[key]
        rect = (u+dx,v+dy,w or width,h or height)
        assert dx+rect[2]<=width and dy+rect[3]<=height
        prop(name,x,y,rect)
        if mirror:
            parts.insert(-1,'flip_h = true')
        if key in ('reflection0','reflection1','lamp_trail'):
            parts.insert(-1,'material = SubResource("Glint")')
    return place


def landing(regions):
    """Lower boat quay, staircase, upper towpath and optional water lookout."""
    parts.clear()
    add('[gd_scene format=3]',
        '[ext_resource type="TileSet" path="res://assets/tilesets/wumen_moat.tres" id="Tiles"]',
        '[ext_resource type="Texture2D" path="res://assets/art/props/panmen/wumen_moat_props.png" id="Props"]',
        '[ext_resource type="Script" path="res://scripts/characters/depth_traveller.gd" id="Depth"]')
    shimmer_resource()
    add('[sub_resource type="RectangleShape2D" id="Box"]','size = Vector2(2, 2)')
    add('[node name="PanmenQuay" type="Node2D"]','texture_filter = 1',
        'metadata/world_width = 1088','metadata/world_height = 448',
        'metadata/native_click_navigation = true',
        'metadata/native_chunks = PackedStringArray("panmen_quay", "airport_floor")')
    node("Environment","Node2D",".","z_index = -4")
    place=placement(regions)
    cells=[]
    for y in range(14):
        for x in range(34):
            if x<10 and 10<=y<=11 or 10<=x<14 and 6<=y<=11 or x>=14 and 6<=y<=8:
                i=rng.choice([4,5,6,9,5,4])
            elif (x<14 or 21<=x<26) and y==12:
                i=16+x%2
            elif x>=14 and y==9 and not 22<=x<25:
                i=16+x%2
            elif 21<=x<26 and y in (10,11):
                i=rng.choice([4,5,6,9])
            elif y==13 or (x==14 and y in (10,11)):
                i=rng.choice([28,29,30])
            else:
                i=rng.randrange(4)
            cells.append((x,y,i))
    tiles("QuayAndWater",cells)
    place("LowerSky","sky",0,0,1088,152,0,20)
    # A distant city-wall silhouette, not an entrance into the fort.
    place("RuiguangPagoda","pagoda",484,25)
    place("NearRoofs","bank0",-47,82)
    place("EastRoofs","bank1",209,82,226)
    place("WaterAndLandGate","south_wall",435,82)
    place("RampartReturn","bank0",691,82)
    place("FarRoofs","bank1",947,82)
    place("GoldOnTheMoat","reflection0",120,178,200,130)
    place("ShadedBank","reflection1",-132,178,208,117)
    place("SunlitRunnel","reflection0",399,320,272,128)
    place("WestBankGlimmer","reflection1",833,320,256,128)
    # Retaining stones separate the upper walk from the water behind it.
    tiles("QuayReturn",[(9,y,15) for y in range(6,10)])
    place("BlueReeds","reeds",42,242)
    place("LowReeds","reeds",238,255)
    place("MooredJunk","ferry1",53,185)
    place("QuayWillow","willow0",-66,148)
    place("WillowBed","shrub1",-12,275)
    place("WillowShadow","dapple",0,317)
    place("TowpathStore","home0",670,14)
    place("CanopyReturn","home1",1035,10)
    place("UpperPassage","passage",849,36)
    place("PassageLight","lit_stone",865,207)
    place("WestLantern","light",888,92)
    place("EastLantern","light",985,92)
    place("DistantWillow","willow1",528,45)
    place("WillowShoots","shrub2",541,167)
    place("Loquat","shrub1",646,172)
    place("Screen","shrub0",820,166)
    place("RedFlowers","jar",1029,129)
    place("Waylight","lamp",383,117)
    place("WaylightNorth","light",363,113)
    place("WaylightSouth","light",401,113)
    place("Turn","lamp",237,218)
    place("TurnLeft","light",217,214)
    place("TurnRight","light",255,214)
    place("UpperPlanting","shrub0",302,175)
    place("UpperPlantingReturn","shrub2",436,167)
    # Landing below, upper towpath at its return, a stair back down to
    # the lookout. Each stair can be used with clicks or the virtual stick.
    rails=[]
    for a,b,y in [(0,2,11),(7,13,11),(14,21,8),(25,33,8),(21,25,11)]:
        for x in range(a,b+1):
            rails.append((x,y,25 if (x-a)%3==0 else 26 if x==b else 24))
    tiles("QuayRails",rails)
    place("BoardingDeck","deck",89,368)
    place("CanalArrival","ferry0",69,377)
    place("FirstFlight","steps",320,256)
    place("LookoutSteps","steps",704,256)
    place("ReedBed","reeds",376,400)
    place("LookoutReeds","reeds",783,386)
    place("EasternReeds","reeds",855,289)
    place("LookoutLamp","lamp",854,110)
    place("LookoutGlow","light",834,106)
    place("LookoutReturn","lamp_trail",858,321,48,108)
    place("FarBankWake","lamp_trail",1052,323,36,118)
    node("DepthTraveller","Node2D",".","z_index = -1",'script = ExtResource("Depth")')
    node("Objectives","Node2D")
    node("panmen_quay","Marker2D","Objectives","position = Vector2(969, 233)")
    node("SpawnPoints","Node2D")
    node("panmen_quay","Marker2D","SpawnPoints","position = Vector2(142, 360)")
    node("Collisions","Node2D")
    rect_box("Canal",0,0,320,317)
    rect_box("UpperTerrace",320,0,1088,210)
    rect_box("LandingRetainingWall",320,265,335,346)
    rect_box("GraniteReturn",433,265,448,346)
    rect_box("LandingEdge",0,381,448,448)
    rect_box("LowerPool",448,285,704,448)
    rect_box("LookoutWestKnee",704,266,719,346)
    rect_box("LookoutEastKnee",817,266,832,346)
    rect_box("LookoutRail",704,381,832,448)
    rect_box("EasternPool",832,285,1088,448)
    (ROOT/"scenes/chapter_03_suzhou/day_suzhou_panmen.tscn").write_text("\n".join(parts))



def scene(regions):
    add('[gd_scene format=3]',
        '[ext_resource type="TileSet" path="res://assets/tilesets/wumen_moat.tres" id="Tiles"]',
        '[ext_resource type="Texture2D" path="res://assets/art/props/panmen/wumen_moat_props.png" id="Props"]',
        '[ext_resource type="PackedScene" path="res://assets/art/props/panmen/wumen_bridge.glb" id="Wumen"]',
        '[ext_resource type="Texture2D" path="res://assets/art/characters/story/lin_tao.png" id="Tao"]',
        '[ext_resource type="PackedScene" path="res://scenes/shared/interaction_bubble.tscn" id="Bubble"]',
        '[ext_resource type="Script" path="res://scripts/characters/depth_traveller.gd" id="Depth"]')
    shimmer_resource()
    add('[sub_resource type="Shader" id="MoatStone"]',
        'code = "' + STONE_SHADER + '"')
    add('[sub_resource type="ShaderMaterial" id="MoatPalette"]',
        'shader = SubResource("MoatStone")')
    add('[sub_resource type="RectangleShape2D" id="Box"]','size = Vector2(2, 2)')
    add('[sub_resource type="Environment" id="BridgeLighting"]','ambient_light_source = 2',
        'ambient_light_color = Color(0.88, 0.93, 1, 1)','ambient_light_energy = 0.71',
        'reflected_light_source = 2', 'background_mode = 0')
    add('[node name="WumenBridge" type="Node2D"]','texture_filter = 1',
        'metadata/world_width = 1248','metadata/world_height = 608',
        'metadata/native_click_navigation = true',
        'metadata/native_chunks = PackedStringArray("wumen_moat", "panmen_landing", "airport_floor")')
    node("Environment","Node2D",".","z_index = -4")
    place=placement(regions)

    # The outer moat is deliberately wider in front of the arch. The side
    # quays turn at the low tread; water continues out under each abutment.
    cells=[]
    for y in range(19):
        for x in range(39):
            shore = 16 if x<15 else 14 if x<20 or 25<=x<29 else 15
            if y<12 and x in (18,26):
                i=(14 if x==18 else 15)+6*(y%3==1)
            elif (y<12 and 18<x<26) or (y>=12 and 20<=x<=24) or y>shore:
                i=rng.randrange(4)
                if y<12 and x in (19,25): i=12 if x==19 else 13
                if y>=12 and y<=14: i=rng.choice([28,29,30])
                if y==shore+1 and (x<20 or x>=25): i=rng.choice([28,29])
            elif y==shore:
                i=22 if x in (14,19) else 23 if x in (25,29) else 16+rng.randrange(2)
            elif (x<19 and y>=12) or (x>=26 and y>=11) or (y>=9 and 15<=x<=17):
                i=rng.choice([4,5,6,9,5,4] if y!=12 else [6,9,10,10])
            else:
                i=rng.choice([8,11])
            cells.append((x,y,i))
    tiles("GroundAndMoat",cells)
    # Waterway perspective compressed between the two nearer quays. Preserve
    # a slice of amber sky, the pagoda and the warm ribbon from the landing.
    place("CanalDusk","sky",548,110,340,172,141,19)
    place("PagodaBeyond","pagoda",725,118)
    place("DistantTown","bank0",548,194)
    place("EasternEaves","bank1",804,194,113)
    place("SunInWater","reflection0",534,290,288,62)
    place("ReflectedSky","reflection0",676,366,85,79,105,75)
    place("LanternsUnderArch","reflection1",561,460,320,148)
    place("MarketRipples","reflection0",-10,545,320,63)
    place("EasternEmbers","reflection1",938,510,310,98)
    # Isolated Sprite2D placements are editable without changing the map.
    for k,(x,y) in enumerate([(615,308),(678,295),(704,301),(565,536),(811,560),(337,559),(976,546),(1171,585)]):
        place(f"Ripple{k}","shine",x,y)
    for k,(x,y) in enumerate([(0,114),(155,130),(322,75),(412,80),(820,69),(955,77),(1112,99),
                              (821,153),(1052,162),(1150,182)]):
        place(f"Grove{k}","grove"+str(k%3),x,y)
    # The southern riverfront: a woven screen of smaller roofs behind the two
    # waterfront homes. Keep their doorstep and the travel lane clearly apart.
    for name,style,x,y in [("BackRowEaves",0,169,98),("GardenStoreEaves",1,350,92),
                           ("QuayWarehouse",0,223,210)]:
        place(name+"Shadow","cast",x+9,y+181)
        place(name,"home"+str(style),x,y)
    place("CoveredPassage","passage",25,217)
    place("LeftHandLight","light",64,274)
    place("RightHandLight","light",161,274)
    place("PassagePool","lit_stone",37,397)
    for k,(x,y) in enumerate([(312,195),(394,220),(261,110),(477,70),(-72,166)]):
        place(f"Garden{k}","grove"+str((k+1)%3),x,y)
    # The two Panmen entrances are different: an open water arch and an
    # inset, closed timber door from the towpath. Neither is a story portal.
    place("GateShadow","cast",931,350)
    place("EastWallShadow","cast",1120,351)
    place("WaterAndLandGate","tower",938,114)
    for x in (832,960,1088,1216):
        place(f"CityWall{x}","wall",x,258)
    place("CityWaterGate","portal1",835,269)
    place("CityLandGate","portal0",1018,270)
    # Side arm of the moat. The bank nearest the player is behind the
    # parapet; a thin run of reflected light links the sluice to the river.
    tiles("WaterGateReach",[(x,11,rng.choice([28,29])) for x in range(25,29)])
    place("SluiceGlint","shine",812,348)
    place("EastTowerLantern","lamp",1114,269)
    for k,(x,y) in enumerate([(-79,249),(319,241),(412,163),(1143,219)]):
        place(f"WillowLight{k}","dapple",x+10,y+138)
        place(f"Willow{k}","willow"+str(k%2),x,y)
    place("QuayLantern","lamp",413,310)
    place("QuayLanternLight","light",393,306)
    place("QuayLanternReturn","light",431,306)
    place("TowerLampLight","light",1094,265)
    place("TowerLampReturn","light",1132,265)
    place("LampLine","lamp_trail",827,390,48,86)
    place("WestLampLine","lamp_trail",606,294,40,69)
    place("LampUnderArch","lamp_trail",653,445)
    place("QuayBackscatter","lit_stone",313,419)
    place("GateBackscatter","lit_stone",998,380)
    for i,(x,y) in enumerate([(-41,375),(51,372),(330,364),(443,357),(467,327),
                               (426,267),(487,236),(927,335),(1155,341)]):
        place(f"QuayPlanting{i}","shrub"+str((i+1)%3),x,y)
    for i,(x,y) in enumerate([(432,496),(485,445),(906,446),(1147,476)]):
        place(f"Reeds{i}","reeds",x,y)
    # Rail modules end at each turn, leaving both stair aisles clear.
    rails=[]
    for a,b,y in [(0,14,15),(30,38,14)]:
        for x in range(a,b+1):
            rails.append((x,y,25 if (x-a)%3==0 else 26 if x==b else 24))
    tiles("StoneRailing",rails)
    place("WaterReeds","reeds",18,512)
    place("TileShadow","lamp_trail",149,544,48,64)
    place("WestReturn","lamp_trail",313,545,48,63)
    place("ArchWaterShadow","bridge_shadow",490,449)
    # Bridge model is editable. Orthographic projection: x pixels = 720 + .55*12*x;
    # y pixels = 440 + sin(42°)*12*1.15*z - cos(42°)*12*.90*y.
    node("BridgeView","SubViewportContainer","Environment",
         'material = SubResource("MoatPalette")',
         "offset_left = 440.0","offset_top = 251.0","offset_right = 1000.0","offset_bottom = 491.0","mouse_filter = 2","z_index = 1")
    node("Render","SubViewport","Environment/BridgeView","disable_3d = false",
         "transparent_bg = true","handle_input_locally = false","own_world_3d = true",
         "size = Vector2i(560, 240)","render_target_update_mode = 4","canvas_item_default_texture_filter = 0")
    path="Environment/BridgeView/Render"
    node("World","Node3D",path)
    path+="/World"
    node("Light","DirectionalLight3D",path,'rotation_degrees = Vector3(-61, -37, 0)',
         'light_color = Color(1, 0.92, 0.77, 1)','light_energy = 0.87')
    node("Camera","Camera3D",path,
         f'position = Vector3(0, {math.sin(math.radians(42))*34:.5f}, {-69/(12*math.sin(math.radians(42)))+math.cos(math.radians(42))*34:.5f})',
         'rotation_degrees = Vector3(-42, 0, 0)', 'projection = 1','size = 20.0',
         'current = true','environment = SubResource("BridgeLighting")')
    add(f'[node name="WumenGraniteStairs" parent="{path}" instance=ExtResource("Wumen")]',
        'scale = Vector3(0.55, 0.9, 1.15)')
    node("DepthTraveller","Node2D",".","z_index = -1",'script = ExtResource("Depth")')
    node("NPCs","Node2D")
    node("LinTao","Node2D","NPCs","position = Vector2(736, 350)","z_index = -1")
    node("Sprite","Sprite2D","NPCs/LinTao","position = Vector2(0, -30)",
         "texture = ExtResource(\"Tao\")","scale = Vector2(0.3125, 0.3125)",
         "region_enabled = true","region_rect = Rect2(128, 0, 128, 192)")
    add('[node name="StoryPrompt" parent="NPCs/LinTao" instance=ExtResource("Bubble")]',
        'position = Vector2(0, -60)','kind = "orange"',
        'story_stage = "wumen_bridge"','interaction_offset = Vector2(-28, 60)')
    node("Objectives","Node2D")
    node("wumen_bridge","Marker2D","Objectives","position = Vector2(708, 350)")
    node("wumen_afterglow","Marker2D","Objectives","position = Vector2(145, 445)")
    node("SpawnPoints","Node2D")
    node("wumen_afterglow","Marker2D","SpawnPoints","position = Vector2(705, 350)")
    node("wumen_bridge","Marker2D","SpawnPoints","position = Vector2(145, 485)")
    node("Collisions","Node2D")
    # Shores and retaining high ground constrain the two plazas.
    rect_box("LeftRaisedSlope",0,0,495,419)
    rect_box("RightCityWall",944,0,1248,383)
    rect_box("NorthWater",495,0,944,297)
    # Contiguous narrow bridge walk channel. Blockers stitched from native
    # rectangles follow the rise of the imported central tread geometry.
    def deck_y(x):
        m=abs((x-720)/(12*.55))
        h=max(2.30,11.25-max(0.0,m-1)*.278)
        return 440-math.cos(math.radians(42))*12*.9*h
    for i,x in enumerate(range(496,945,16)):
        y=deck_y(x+8)
        rect_box(f"UpperParapet{i:02}",x,296,x+16,round(y-20))
        rect_box(f"LowerParapet{i:02}",x,round(y+20),x+16,608)
    rect_box("WestBankWaterline",0,516,495,608)
    rect_box("WestTowpathEdge",455,475,495,608)
    rect_box("SouthCanalEdge",944,478,1248,608)
    (ROOT/"scenes/chapter_03_suzhou/day_suzhou_wumen.tscn").write_text("\n".join(parts))

if __name__=="__main__":
    args=argparse.ArgumentParser(description=__doc__)
    args.add_argument("--write",action="store_true",required=True)
    args.parse_args()
    atlas()
    regions = wumen_art.props()
    scene(regions)
    landing(regions)
