"""Offline Godot authoring. Generates the saved Chongqing-specific stage and rooms."""
import base64
from pathlib import Path
import random
import struct
import yuzhong_frontage as frontage
from city_depth import compose as compose_depth
import paint_liziba_hall as hall
from PIL import Image, ImageDraw

HOME=Path(__file__).resolve().parents[2]
SC=HOME/"scenes/chapter_09_chongqing"
ART=HOME/"assets/art/backgrounds/chongqing"
TILES=HOME/"assets/tilesets"
BASE="res://scenes/chapter_09_chongqing/"
FONT="res://assets/art/ui/fonts/noto_sc.otf"
STOCK="res://assets/art/vehicles/chongqing/"
CAST="res://assets/art/characters/crowds/residents.png"
HEIGHT=224
WIDTH=640

def godvec(*args):
    return ("Vector2" if len(args)==2 else "Vector3")+"("+", ".join(f"{a:.5g}" for a in args)+")"

class World:
    def __init__(self,camera,rotation,zoom,height=HEIGHT,transparent=False):
        self.camera=camera;self.rotation=rotation;self.zoom=zoom
        self.height=height;self.transparent=transparent
        self.materials={};self.meshes={};self.nodes=[]
    def box(self,name,x,y,z,w,h,d,color):
        self.materials.setdefault(color,'Color_'+color)
        dims=(w,h,d)
        mesh=self.meshes.setdefault(dims,"Box_"+str(len(self.meshes)))
        self.nodes.append((name,(x,y,z),mesh,color))
    def save(self,name,train=None):
        t=['[gd_scene format=3]','']
        if train is not None:
            t += [f'[ext_resource type="PackedScene" path="{BASE}parts/liziba_stock.tscn" id="RollingStock"]','']
        for color,mat in self.materials.items():
            c=', '.join(f'{int(color[i:i+2],16)/255:.5f}' for i in (0,2,4))
            t += [f'[sub_resource type="StandardMaterial3D" id="{mat}"]','shading_mode = 0',f'albedo_color = Color({c}, 1)','']
        for dim,n in self.meshes.items():
            t += [f'[sub_resource type="BoxMesh" id="{n}"]',f'size = {godvec(*dim)}','']
        t += [
            f'[node name="{name}" type="Node2D"]','texture_filter = 1','',
            '[node name="Frame" type="SubViewportContainer" parent="."]',
            f'offset_right = {WIDTH}.0',f'offset_bottom = {self.height}.0','mouse_filter = 2','stretch = true','',
            '[node name="Render" type="SubViewport" parent="Frame"]','own_world_3d = true','gui_disable_input = true',
            f'size = Vector2i({WIDTH}, {self.height})','render_target_update_mode = 2',
            *(['transparent_bg = true'] if self.transparent else []),'',
            '[node name="Set" type="Node3D" parent="Frame/Render"]','',
            '[node name="Camera" type="Camera3D" parent="Frame/Render/Set"]',
            f'position = {godvec(*self.camera)}',f'rotation_degrees = {godvec(*self.rotation)}',
            'projection = 1',f'size = {self.zoom:.5g}','far = 240.0','current = true','',
        ]
        for component,at,m,c in self.nodes:
            # Every structure has an editable visible mesh. The guideway
            # coordinates are exportable without a collider-building tool.
            t += [f'[node name="{component}" type="MeshInstance3D" parent="Frame/Render/Set"]',
                  f'position = {godvec(*at)}','cast_shadow = 0',f'mesh = SubResource("{m}")',
                  f'material_override = SubResource("{self.materials[c]}")','']
        if train is not None:
            t += ['[node name="Train" parent="Frame/Render/Set" instance=ExtResource("RollingStock")]',
                  f'position = {godvec(*train)}','']
        (SC/"parts"/(name+".tscn")).write_text("\n".join(t).rstrip()+"\n")

def consist():
    t=["[gd_scene format=3]","",
       f'[ext_resource type="PackedScene" path="{STOCK}liziba_qkz2_cab.glb" id="Cab"]',
       f'[ext_resource type="PackedScene" path="{STOCK}liziba_qkz2_coach.glb" id="Coach"]',"",
       '[node name="LizibaFourCarMonorail" type="Node3D"]',
       'metadata/beam_width_m = 0.85','metadata/rail_to_floor_m = 1.13','']
    pitch=14.8*.395
    for n,asset,x,reverse in (("TailCab","Cab",0,False),("Coach2","Coach",pitch,False),
                               ("Coach3","Coach",2*pitch,False),("DrivingCab","Cab",4*pitch,True)):
        t.extend([f'[node name="{n}" parent="." instance=ExtResource("{asset}")]',
                  f'position = {godvec(x,0,0)}','scale = Vector3(0.395, 1, 1)',
                  *(['rotation_degrees = Vector3(0, 180, 0)'] if reverse else []),''])
    (SC/"parts/liziba_stock.tscn").write_text("\n".join(t))

def guideway(b,index,z,height):
    # Continuous 850 mm concrete beam. Top is exactly stock origin Y.
    b(f"GuideBeam{index}",0,height-.57,z,178,1.14,.85,"9a9791")
    b(f"GuideTop{index}",0,height-.045,z,178,.09,.849,"b6b1a5")
    for x in (-48,-34,-20,-6,33,47):
        ident=str(x).replace("-","W")
        b(f"Pier{index}_{ident}",x,(height-1.14)/2-1.2,z,1.36,height+1.26,1.52,"858a88")
        b(f"PierCap{index}_{ident}",x,height-1.7,z,3.3,.73,2.35,"9b9a90")
        b(f"BeamExpansion{index}_{ident}",x,height-.025,z,.071,.048,.851,"626b69")
    for side in (-1,1):
        b(f"ConductorShadow{index}_{side}",0,height-.68,z+side*.404,178,.105,.037,"616765")

def outdoor():
    height=15.1
    s=World((-12.8,15.9,46),(-2.3,-15.7,0),31)
    b=s.box
    for i,c in enumerate(("8491a0","8e9ca6","a0aab0","aeb3ad","b7b9ab")):
        b(f"SkyHaze{i}",2,51-i*7,-84,220,7.1,4,c)
    b("SkyHazeLow",1,6,-83,214,27.8,5,"aab4af")
    for i,(x,h,z,w,c) in enumerate([(-32,12,-47,21,"647983"),(-13,16,-44,24,"607783"),(10,13,-47,18,"67818a"),
                                    (-36,7,-34,24,"677f83"),(-9,9,-36,21,"617b80"),(18,10,-34,27,"607881")]):
        b(f"DistantJialingRidge{i}",x,h/2,z,w,h,6,c)
    b("JialingRiver",0,.42,-32,202,4.5,10,"7293a0")
    for i in range(21):
        x=-51+i*4.7
        b(f"RiverGlint{i}",x,.16+(i%5)*.52,-26+(i%4)*.12,2.2+(i%3)*1.5,.060,.18,("9eb2ae","88a3a8","608990")[i%3])
    for i,(x,h,z,w) in enumerate([(-38,16,-28,6),(-29,9,-36,6),(-24,8,-38,4),(-17,10,-33,6),(-12,21,-29,7),(-4,17,-22,6),
                                   (18,25,-23,6),(31,19,-25,6),(37,11,-23,8)]):
        b(f"TerraceBlock{i}",x,h/2,z,w,h,4.3,("b5a79b","a39184","8799a0","687f8b")[i%4])
        b(f"TerraceRoof{i}",x,h,z,w+.35,.50,4.6,"7b8a87")
        for y in range(3,int(h),3):
            for j in range(3):
                b(f"TerraceWindow{i}_{y}_{j}",x+(j-1)*w*.29,y,z+2.16,w*.17,.91,.07,
                  ("4a6b7b","5e7885","776f60")[(i+j+y)%3])
    b("LowerStrata",0,-.72,1,172,2.6,24,"77817b")
    b("LizibaStreetEdge",0,.14,9.6,178,.38,4.1,"868681")
    b("LizibaStreetStripe",0,.35,9.8,168,.035,.24,"c7b48e")
    for x in (-34,-21,-9,29,40):
        key=str(x).replace("-","W")
        b(f"TerraceRetaining{key}",x,1.4,4.3,9.7,3.4,3.5,"8c8a7b")
        b(f"TerraceRetainingCap{key}",x,3.2,5.75,9.8,.30,.9,"a19c8d")
    guideway(b,0,0,height)
    guideway(b,1,-4.4,height)
    # The residential building is independent masonry above two genuine
    # structural holes. Keep the unlit portal gaps clear for the full car.
    b("TowerPodium",13,6.64,-2.2,15.7,13.5,11.9,"baaa91")
    b("OuterPodiumSkin",13,6.8,3.85,15.85,13.7,.42,"c5b59a")
    b("ResidentialCore",13,34.6,-2.15,15.7,29.2,11.8,"c6b495")
    b("ResidentialFront",13,34.9,3.83,15.82,29.0,.44,"c5ad89")
    b("LeftPortalCheek",5.2,17.67,2.87,.62,6.2,2.02,"9f8d78")
    b("RightPortalCheek",20.8,17.67,2.87,.62,6.2,2.02,"9f8d78")
    b("PortalRearWall",13,17.7,-7.0,15.9,6.1,1.12,"736f69")
    b("PortalCentralSeparator",13,17.2,-2.20,15.9,5.6,.37,"948877")
    b("PortalLintel",13,20.00,-2.2,16.25,.50,11.9,"9b907f")
    b("PortalUpperReveal",13,20.42,3.92,16.1,.33,.67,"decbac")
    b("ConcreteStationCoreFace",13,17.6,3.72,15.7,5.8,.41,"b7a48a")
    for j,x in enumerate((6.25,8.77,11.40,14.12,16.84,19.43)):
        b(f"PortalFaceMullion{j}",x,17.5,4.0,.28,4.62,.27,"d0bc9c")
        b(f"StationWindow{j}",x-.7,17.45,4.06,1.14,2.82,.12,"546d78")
        b(f"StationWindowReflection{j}",x-.70,18.2,4.14,1.01,.33,.052,"81979b")
    for y in range(3,49,3):
        if 14<=y<=20: continue
        width=15.4 if y>19 else 15.61
        b(f"FloorLedge{y}",13,y,4.17,width,.15,.56,"ddd0b6" if y>20 else "9e9a89")
        b(f"LeftElevationBand{y}",5.06,y,-1.96,.18,.16,11.6,"b19d83")
        for j,x in enumerate((6.7,9.18,11.77,14.23,16.84,19.44)):
            b(f"TowerPanel{y}_{j}",x,y+1.19,4.18,1.58,1.78,.07,"ab997f")
            b(f"TowerWindow{y}_{j}",x-.08,y+1.2,4.25,1.13,1.43,.09,
              ("586f77","708185","a69876")[(y+j)%3])
            b(f"TowerMullion{y}_{j}",x-.04,y+1.2,4.34,.075,1.45,.09,"d0bd9a")
        for j,z in enumerate((-6,-3.4,-.95,1.45)):
            b(f"WestWindows{y}_{j}",5.04,y+1.15,z,.17,1.40,1.30,"7a8180")
    b("YellowCornerPier",5.15,31.8,4.02,.62,23.1,.78,"d6ba94")
    b("UpperServiceBay",22.5,9.2,1.6,3,16,6.4,"8e9180")
    b("ServiceBalcony",23,9.2,5.1,4.9,.27,2.6,"b2ab95")
    b("ViewingDeckBack",0,.42,11.8,164,.82,6,"95958a")
    for i,x in enumerate(range(-35,46,4)):
        b(f"ViewRailPost{i}",x,1.09,12.7,.18,1.43,.28,"637b81")
    b("ViewRailTop",0,1.78,12.7,107,.19,.30,"a1aca5")
    b("ViewRailLower",0,.81,12.7,107,.12,.22,"7c9396")
    s.save("liziba_exterior",(-40,height,0))

def deck_entries():
    s=World((0,1.43,19.5),(-2,0,0),3.35,98,transparent=True)
    b=s.box
    for x,key in [(5.58,"Stair"),(8.66,"Lift")]:
        b(key+"SimpleHeader",x,2.53,0,2.59,.32,.25,"586956")
        b(key+"FrameLeft",x-1.25,1.20,0,.13,2.39,.37,"a6ada0")
        b(key+"FrameRight",x+1.25,1.20,0,.13,2.39,.37,"a6ada0")
        b(key+"EnclosedWell",x,1.14,-.78,2.44,2.25,.59,"566b6e")
        b(key+"Sill",x,.06,.1,2.47,.11,.48,"a1a598")
        if key=="Lift":
            b("LiftLeftLeaf",x-.54,1.13,-.22,1.03,2.18,.16,"9aaead")
            b("LiftRightLeaf",x+.54,1.13,-.22,1.03,2.18,.16,"849c9f")
            b("LiftPanel",x+1.37,1.106,.10,.17,.35,.10,"758d81")
        else:
            for i in range(10):
                b(f"LeadStairTread{i}",x,.14+i*.145,.04-i*.092,2.22,.146,.23,"8d988c")
                b(f"LeadStairNose{i}",x,.209+i*.145,.167-i*.092,2.22,.03,.08,"c2b797")
    s.save("liziba_deck_entries")


def connector(kind):
    s=World((0,6.45,25),(-8,0,0),7.25,transparent=True)
    b=s.box
    lift=kind=="lift"
    b("RetainingWall",0,3.7,-5,25,9,1.5,"928d81")
    for i in range(8):
        b(f"Joint{i}",0,.35+i*.91,-4.1,24,.035,.12,"747773")
    b("LandingBase",0,-.02,-.80,25,.82,9.6,"777d76")
    b("LandingLip",0,.38,2.35,25,.1,.35,"afb0a0")
    b("RoofFascia",0,6.79,1.2,24,.59,2.7,"49616c")
    for j,x in enumerate((-8.2,-2.5,3.2,8.9)):
        b(f"EaveLight{j}",x,6.43,2.65,3.6,.11,.38,"d0cdac")
    if lift:
        for j,x in enumerate((1.05,6.6)):
            b(f"LiftRecess{j}",x,1.43,.2,2.65,2.79,.45,"414f57")
            b(f"LiftDoorL{j}",x-.57,1.34,.55,1.04,2.42,.24,"899fa0")
            b(f"LiftDoorR{j}",x+.57,1.34,.55,1.04,2.42,.24,"aab7ad")
            b(f"LiftGlassL{j}",x-.58,1.72,.71,.19,1.40,.078,"65848b")
            b(f"LiftGlassR{j}",x+.58,1.72,.71,.19,1.40,.078,"65848b")
            b(f"LiftFrame{j}",x,2.66,.58,2.7,.19,.43,"b8c0b1")
            b(f"LiftCallPad{j}",x+1.47,1.18,.67,.26,.38,.16,"687d80")
            b(f"LiftSignal{j}",x+1.47,1.22,.80,.11,.11,.12,"b4b971")
        b("LiftWayfinding",3.6,3.57,.80,9.0,.53,.38,"476663")
    else:
        b("StairOpening",6.05,2.68,-1.9,5.95,4.7,.60,"49585b")
        for i in range(14):
            y=.58+i*.235;z=1.20-i*.21
            b(f"Tread{i}",6.05,y,z,4.48,.245,.35,"a7a69a" if i%2 else "909486")
            b(f"ContrastNose{i}",6.05,y+.10,z+.21,4.48,.036,.032,"d9caa0")
        for j,x in enumerate((3.73,8.35)):
            b(f"HandrailFoot{j}",x,1.12,1.4,.15,1.46,.18,"728e92")
            for i in range(12):
                b(f"Handrail{j}_{i}",x,1.58+i*.235,1.2-i*.21,.16,.12,.27,"b8c7b8")
        b("StairHeader",6.05,4.52,.65,5.22,.53,.46,"4e665e")
        for i,x in enumerate((-9,-7.8,-6.6,-5.4)):
            b(f"LookoutPost{i}",x,1.76,1.9,.17,1.56,.29,"607980")
        b("LookoutTop",-7.2,2.54,2.0,4.4,.15,.29,"a9bbaf")
    s.save("liziba_lift_interiors" if lift else "liziba_stair_landings")

def station(kind):
    if kind=="concourse":
        hall.write()
        return
    platform=kind=="platform"; arrival=kind=="arrival"
    height=217
    s=World((0,6.38 if platform else 5.26,19.5),(-6,0,0),7.7,height,transparent=True)
    b=s.box
    b("StationBacking",0,3.18,-5.25,26,9,2.8,"b0a48e" if arrival else "899b9d")
    b("CeilingShell",0,7.50,1.35,26,1.7,4,"687d82")
    for i,x in enumerate(range(-10,13,4)):
        b(f"FlushLight{i}",x,6.6,3.62,3.3,.11,.68,"d7d6bd")
        b(f"Pillar{i}",x,3.5,2.08,.47,6.67,.73,"abb7b0" if platform else "bdaf91")
        b(f"PillarPlinth{i}",x,.55,2.24,.61,.62,.95,"7b8985")
    b("StationStageFloor",0,-.58,0,26,.73,10,"73858a" if platform else "948d7a")
    b("IdentityRibbon",0,5.44,2.11,25,.39,.45,"719766")
    if platform:
        b("TrackGap",0,1.24,-4.85,25,4.9,.46,"3b5664")
        # Platform at y=1.13, exactly level with the stock floor; clear in
        # z instead of cutting into the straddle beam or guide housings.
        b("Beam",0,-.56,-1.85,49,1.12,.85,"a1a099")
        b("PlatformSill",0,1.03,.315,26,.20,1.20,"b5ab96")
        b("SafetyEdge",0,1.132,1.03,26,.036,.22,"d6bb76")
        for i,x in enumerate([-10,-8.02,-6.04,-4.06,-2.08,-.10,1.88,3.86,5.84,7.82,9.8,11.78]):
            if abs(x-7.82)<.1: continue
            b(f"ScreenPost{i}",x,2.56,.11,.066,2.86,.16,"9dafb0")
            b(f"ThinPanel{i}",x+.91,1.89,.11,1.74,.65,.04,"8a9fa3")
            b(f"ScreenJamb{i}",x+.8,2.55,.11,.09,2.78,.16,"58727c")
        b("BoardingPostLeft",7.05,2.65,.10,.13,3.04,.21,"96a99f")
        b("BoardingPostRight",8.59,2.65,.10,.13,3.04,.21,"96a99f")
        b("BoardingLight",7.82,4.2,.19,1.7,.19,.28,"c0c999")
        b("OpenTrainVestibule",7.82,2.04,-.34,.62,1.86,.028,"304754")
        b("OpenTrainSill",7.82,1.137,-.34,.62,.047,.03,"d1ba82")
        s.save("liziba_platform_shell",(-13.935,0,-1.85))
    else:
        b("TicketWallInset",-4.3,3.4,-2.41,6.8,4.3,.45,"5f767e")
        b("RoutePanel",-4.5,4.45,-2.03,5.6,1.1,.13,"97aaa8")
        for i in range(4):
            b(f"PanelLine{i}",-4.4,4.09+.21*i,-1.96,4.3-.31*i,.036,.127,("75936a","6f8184","778a85","657c76")[i])
        for i,x in enumerate((-5.8,-4.12)):
            b(f"MachineCase{i}",x,1.31,-.30,1.23,2.53,.79,"7c8e93")
            b(f"MachineScreen{i}",x,1.84,.14,.8,.53,.12,"557581")
            b(f"MachineScreenInset{i}",x,1.84,.22,.59,.34,.09,"9bb6b3")
            b(f"MachineSlot{i}",x,.96,.16,.59,.12,.088,"536971")
        for i,x in enumerate((-.65,1.18)):
            b(f"FarePlinth{i}",x,.56,.69,.44,1.07,1.93,"95a5a2")
            b(f"FareScanner{i}",x,.99,1.22,.26,.17,.24,"749c74")
        b("PassageRecess",6.68,2.76,-4.08,4.78,5.12,.4,"4b656c")
        b("PassageDoorLeft",4.22,2.8,1.18,.21,5.4,.60,"a2a99c")
        b("PassageDoorRight",9.13,2.8,1.18,.21,5.4,.60,"a2a99c")
        for i in range(8):
            if not arrival: break
            b(f"JiaochangkouStep{i}",6.7,.56+i*.26,-.24-i*.30,4.40,.23,.41,"a5a490")
            b(f"JiaochangkouNose{i}",6.7,.66+i*.26,-.03-i*.30,4.36,.04,.07,"756f64")
        s.save("liziba_jiaochangkou_exit" if arrival else "liziba_concourse_shell")

def make_tiles():
    image=Image.new("RGBA",(256,128))
    d=ImageDraw.Draw(image)
    bases=[("797c72","818175","888879","72786f","818579","777c72","878677","83837a"),
           ("a7a49a","9e9d94","a4a299","a49f94","898d85","91938a","969489","9a988e"),
           ("687b7f","68777d","66797c","718283","6f7f80","6d7b80","77868a","6a7879")]
    rng=random.Random(620)
    for y,pal in enumerate(bases):
        for x,c in enumerate(pal):
            a=32*x;b=32*y
            d.rectangle((a,b,a+31,b+31),"#"+c)
            for i in range(31):
                xx=a+rng.randrange(32); yy=b+rng.randrange(32)
                d.point((xx,yy),("#a7a69a","#535b57","#a0a399")[i%3])
            if x in (4,5,6,7):
                d.line((a,b,a+31,b),"#646961" if y<2 else "#4e666b")
                d.line((a,b+1,a+31,b+1),"#9c9b8c")
            if x in (6,7):
                d.line((a,b,a,b+31),"#646961")
    for x in range(8):
        a=32*x;b=96
        if x==0:
            d.rectangle((a,b+15,a+31,b+20),"#bdb080")
            for y in (16,18): d.line((a,b+y,a+31,b+y),"#d6c796")
        if x==1:
            d.rectangle((a+13,b,a+18,b+31),"#baa878")
            for xx in (14,17): d.line((a+xx,b,a+xx,b+31),"#d8c695")
        if x==2:
            d.rectangle((a+2,b+4,a+29,b+27),"#b9a77c")
            for i in range(5):
                for j in range(4): d.rectangle((a+4+i*5,b+6+j*6,a+6+i*5,b+8+j*6),"#dacba0")
    image.save(ART/"liziba_tiles.png",optimize=True)
    entries="\n".join(f"{x}:{y}/0 = 0" for y in range(4) for x in range(8))
    (TILES/"chongqing_liziba.tres").write_text(f'''[gd_resource type="TileSet" format=3 uid="uid://d1x83j6trmt8o"]

[ext_resource type="Texture2D" uid="uid://crys4fhsrkmwk" path="res://assets/art/backgrounds/chongqing/liziba_tiles.png" id="Tile"]

[sub_resource type="TileSetAtlasSource" id="Layout"]
texture = ExtResource("Tile")
texture_region_size = Vector2i(32, 32)
{entries}

[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("Layout")
''')

def layered_tiles(items):
    return base64.b64encode(b"\0\0"+b"".join(struct.pack("<hhhhhh",x,y,0,a,b,0) for x,y,a,b in items)).decode()

def floor(name,items,off=0):
    return f'''[node name="{name}" type="TileMapLayer" parent="Environment"]
position = Vector2(0, {off})
texture_filter = 1
tile_map_data = PackedByteArray("{layered_tiles(items)}")
tile_set = ExtResource("Floor")
collision_enabled = false

'''

def marker(group,name,x,y,to=""):
    return f'''[node name="{name}" type="Marker2D" parent="{group}"]
position = Vector2({x}, {y})
''' + (f'metadata/destination = "{to}"\n' if to else "")+"\n"

def sign(name,x,y,w,m,text,h=28,size=11):
    return f'''[node name="{name}Plate" type="ColorRect" parent="Signage"]
offset_left = {x}.0
offset_top = {y}.0
offset_right = {x+w}.0
offset_bottom = {y+h}.0
mouse_filter = 2
color = Color({m}, 1)

[node name="{name}" type="Label" parent="Signage"]
offset_left = {x}.0
offset_top = {y}.0
offset_right = {x+w}.0
offset_bottom = {y+h}.0
mouse_filter = 2
theme_override_fonts/font = ExtResource("Font")
theme_override_font_sizes/font_size = {size}
theme_override_colors/font_color = Color(0.94,0.92,0.85,1)
text = "{text}"
horizontal_alignment = 1
vertical_alignment = 1

'''

def actor(name,x,y,row,side=0):
    return f'''[node name="{name}" type="Node2D" parent="NPCs"]
position = Vector2({x}, {y})

[node name="Sprite" type="Sprite2D" parent="NPCs/{name}"]
position = Vector2(0,-27)
scale = Vector2(0.5625, 0.5625)
texture = ExtResource("Crowd")
region_enabled = true
region_rect = Rect2({side*64}, {row*96}, 64, 96)

'''

def room(id,arch,theme,text,hints,exits,roles,spawn=(79,240),min_y=224):
    plate="0.19,0.28,0.30" if theme!=2 else "0.23,0.38,0.32"
    t=f'''[gd_scene format=4]

[ext_resource type="PackedScene" path="{BASE}parts/{arch}.tscn" id="Stage"]
[ext_resource type="TileSet" path="res://assets/tilesets/chongqing_liziba.tres" id="Floor"]
[ext_resource type="FontFile" path="{FONT}" id="Font"]
[ext_resource type="Texture2D" path="{CAST}" id="Crowd"]
{frontage.TEX}

[node name="{id}" type="Node2D"]
texture_filter = 1
metadata/room_id = "{id}"
metadata/title = "{text}"
metadata/hint = "{hints}"
metadata/bounds = Rect2(40, {min_y}, 566, 43)

[node name="Environment" type="Node2D" parent="."]

[node name="FloorColour" type="ColorRect" parent="Environment"]
offset_right = 640.0
offset_bottom = 360.0
mouse_filter = 2
color = Color(0.23,0.27,0.27,1)

'''
    if id!="cq_liziba_concourse":
        t+=floor("WalkableFloor",[(x,y,(x*7+y*3+x*y)%8,theme) for y in range(6,12) for x in range(20)])
    t+='''[node name="NativeSet" parent="Environment" instance=ExtResource("Stage")]

'''
    if theme==0:
        header='[ext_resource type="PackedScene" path="'+BASE+'parts/liziba_deck_entries.tscn" id="Entries"]'
        t=t.replace(f'[ext_resource type="FontFile" path="{FONT}" id="Font"]',f'[ext_resource type="FontFile" path="{FONT}" id="Font"]\n'+header)
        t+='[node name="DeckEntries" parent="Environment" instance=ExtResource("Entries")]\nposition = Vector2(0, 126)\n\n'

    bars=[(i,0,0,3) for i in range(2,19)]
    if id!="cq_liziba_concourse":
        t+=floor("TactileRoute" if theme!=0 else "ViewpointInlay",bars,226 if theme==2 else 253)
        t+=frontage.decorate(id)
    for key in ("Signage","SpawnPoints","Exits","Traversal","NPCs"):
        t+=f'[node name="{key}" type="Node2D" parent="."]\n\n'
    t+=marker("SpawnPoints","StreetEntry",*spawn)
    if id.endswith("concourse"):
        t+=marker("SpawnPoints","FromStairs",70,243)+marker("SpawnPoints","FromLift",109,247)
    if id.endswith("arrival"):
        t+=marker("SpawnPoints","from_liziba",82,245)
    if id.endswith("stairs"):
        t+=marker("Traversal","Up",512,107)
    if id.endswith("lift"):
        t+=marker("Traversal","Up",526,171)
    if id.endswith("concourse"):
        t+=marker("Traversal","Up",529,169)
    for i,(name,pos,q) in enumerate(exits):
        x,y=pos
        t+=marker("Exits",name,x,y,q)
    for i,(tag,x,y,w,label) in enumerate(hints_signs[id]):
        t+=sign(tag,x,y,w,plate,label,h=21 if tag=="TrainFilm" else 29,size=9 if tag=="TrainFilm" else (10 if i>0 else 11))
    for details in roles: t+=actor(*details)
    (SC/(id+".tscn")).write_text(compose_depth(id,t).rstrip()+"\n")

hints_signs={
 "cq_liziba_viewpoint":[("StreetRailID",16,17,150,"2  ·  李子坝 LIZIBA"),("TrainFilm",75,139,102,"看火车  •  Watch train"),("StairWay",439,122,85,"楼梯 · Stairs"),("LiftWay",538,122,76,"电梯 · Lift")],
 "cq_liziba_stairs":[("ToConcourse",445,80,132,"↑  站厅 Concourse")],
 "cq_liziba_lift":[("LiftDirection",443,79,148,"↑  站厅 Concourse")],
 "cq_liziba_concourse":[],  # Wayfinding is attached to the actual sign housings in the hall prefab.
 "cq_liziba_platform":[("Platform",15,36,219,"2  ·  李子坝 LIZIBA PLATFORM"),("JiaochangkouDirection",288,54,283,"较场口方向 · Toward Jiaochangkou"),("Board",497,85,103,"上车 · Board")],
 "cq_liziba_arrival":[("ArrivalName",15,34,222,"2  ·  较场口 JIAOCHANGKOU"),("UpperExit",476,78,127,"出站 · Street ↑")],
}

def build():
    consist();outdoor();deck_entries();connector("stairs");connector("lift")
    for k in ("concourse","platform","arrival"): station(k)
    make_tiles()
    P="cq_liziba_"
    room(P+"viewpoint","liziba_exterior",0,"LIZIBA  •  RIVERSIDE VIEWPOINT",
         "Watch the train from the viewing rail, or take the stairs or lift.",
         [("WatchTrain",(123,239),"establishing"),("Stairs",(483,244),P+"stairs"),("Lift",(575,244),P+"lift")],
         [("LookingUp",328,236,4,2),("WaitingAtTheRail",219,224,2,3)])
    room(P+"stairs","liziba_stair_landings",1,"LIZIBA  •  STAIRS",
         "Go up the main staircase to the concourse, or return to the viewpoint.",
         [("Back",(59,243),P+"viewpoint"),("Landing",(522,241),P+"concourse")],
         [("RestingAtLanding",324,250,0,3)],spawn=(118,243))
    room(P+"lift","liziba_lift_interiors",1,"LIZIBA  •  LIFT",
         "Use the lift to reach the concourse.",
         [("Back",(59,243),P+"viewpoint"),("Doors",(522,241),P+"concourse")],
         [("LiftVisitor",312,250,4,2)],spawn=(118,243))
    room(P+"concourse","liziba_concourse_shell",1,"LIZIBA  •  CONCOURSE",
         "Follow the green Line 2 signs towards Jiaochangkou.",
         [("Viewpoint",(54,241),P+"viewpoint"),("Platform",(541,237),P+"platform")],
         [("StationStaff",321,246,3,0)],spawn=(97,247))
    room(P+"platform","liziba_platform_shell",2,"LIZIBA  •  LINE 2 PLATFORM",
         "Board the train towards Jiaochangkou. Stay behind the tactile edge.",
         [("Concourse",(54,241),P+"concourse"),("Train",(541,238),"ride")],
         [("WaitingPassenger",384,254,2,2)],spawn=(98,245),min_y=234)
    room(P+"arrival","liziba_jiaochangkou_exit",1,"JIAOCHANGKOU  •  UPPER EXIT",
         "Take the street exit. Meet the courier by the steps outside.",
         [("UpperStreet",(537,239),"cq_jiaochangkou_upper")],
         [("JiaochangkouVisitor",292,228,1,3)],spawn=(82,245))

if __name__=="__main__": build()
