#!/usr/bin/env python3
"""Stage the authored Liziba architecture pass (does not overwrite the checkout).
The values below are authored set dressing, not runtime scenery or a building survey.
"""
import argparse
import re
from collections import defaultdict
from pathlib import Path

ARCH = "res://scenes/chapter_09_chongqing/parts/liziba_hillside_architecture.tscn"
SET = "Frame/Render/Set"
args = argparse.ArgumentParser(description=__doc__)
args.add_argument("--source", type=Path, required=True)
args.add_argument("--output", type=Path, required=True)
opt = args.parse_args()
src = opt.source.read_text()
assert "HillsideArchitecture" not in src
opt.output.mkdir(parents=True, exist_ok=True)
outside, kit = (opt.output / n for n in ("liziba_exterior.tscn", "liziba_hillside_architecture.tscn"))
assert not outside.exists() and not kit.exists()

def v(parts):
    return "Vector3(" + ", ".join(f"{x:.4g}" for x in parts) + ")"

def rgba(h):
    return "Color(" + ", ".join(f"{int(h[i:i+2],16)/255:.5f}" for i in (0,2,4)) + ", 1)"

palette = {
    "MintWall":"a1b4aa","MintReturn":"899f97","MintPier":"839a91",
    "UpperSlab":"cbcbb8","SillShade":"667d75","ResidentialGlaze":"506a74","BlueWindow":"64818a",
    "UnlitGlaze":"778483","Curtain":"9a967a","RoofBlue":"7e9fa3","RoofCap":"c6cbbf",
    "BrickPodium":"ac795b","PodiumShadow":"98634d","PodiumPier":"b58a72","SandCap":"d3ba96",
    "TransitLintel":"d1c3a7","StationLowerWall":"a99178","StationInfill":"aa9279",
    "ServiceStone":"8e9180","RebarShade":"565b56","RoofShadow":"788077",
    "FarPale":"a2aa9e","FarRoof":"adb3a6","FarBlue":"839b9a","FarBrick":"9e8e81","FarWindow":"687f80",
    "DistantHill":"82958b","MiddleHill":"657e70","NearHill":"4d6b55","NearCut":"637961",
    "EvergreenShadow":"345044","EvergreenMid":"47634d","CanopyLight":"617754","TerraceBase":"657063",
}
parts = []
boxes = {}
meshes = {}
def box(name, pos, size, material, parent="."):
    si=tuple(round(x,3) for x in size)
    mesh=boxes.setdefault(si, f"Shape{len(boxes)+1:03d}")
    parts.append((name,parent,pos,mesh,material,None,None))
def other(name, parent, pos, mesh, material, scale=None, rot=None):
    parts.append((name,parent,pos,mesh,material,scale,rot))
def group(name, at=(0,0,0)):
    parts.append((name,".",at,None,None,None,None))
def primitive(name, kind, props):
    meshes[name]=(kind,props)
def node_text():
    for name,parent,pos,mesh,material,scale,rotation in parts:
        typ="MeshInstance3D" if mesh else "Node3D"
        yield f'[node name="{name}" type="{typ}" parent="{parent}"]\nposition = {v(pos)}\n'
        if scale:yield f"scale = {v(scale)}\n"
        if rotation:yield f"rotation_degrees = {v(rotation)}\n"
        if mesh:
            yield f'cast_shadow = 0\nmesh = SubResource("{mesh}")\nmaterial_override = SubResource("{material}")\n'
        yield "\n"

# Capped residential frame. Each glazing back (glass + mullion) overlaps its
# frame's front; the frame back overlaps the real façade. Top soffits and
# roof cap are above all window rows. The end portals are not filled here.
group("RailHouseDetails")
g="RailHouseDetails"
box("CommercialTransferSpandrel",(13,14.02,3.88),(15.68,1.5,.85),"StationLowerWall",g)
box("TransferSill",(13,14.72,4.12),(15.8,.19,.48),"TransitLintel",g)
box("BandFramingWest",(5.28,17.6,3.83),(.3,5.69,.75),"TransitLintel",g)
box("BandFramingEast",(20.72,17.6,3.83),(.3,5.69,.75),"TransitLintel",g)
for j,x in enumerate((6.45,9.06,11.69,14.31,16.93,19.55)):
    box(f"StationStoneWindowRebate{j}",(x,17.64,3.96),(1.57,2.94,.27),"SillShade",g)
    box(f"StationRecessedGlass{j}",(x,17.64,4.076),(1.31,2.66,.08),"ResidentialGlaze",g)
    box(f"StationGlassReflection{j}",(x,18.38,4.111),(1.28,.22,.04),"BlueWindow",g)
    box(f"StationHorizontalFrame{j}",(x,18.07,4.126),(1.36,.09,.08),"TransitLintel",g)
    box(f"StationVerticalFrame{j}",(x+.26,17.64,4.126),(.07,2.67,.08),"TransitLintel",g)
box("ResidentialRoofSoffit",(13,49.26,-2.15),(16.37,.49,12.5),"RoofCap",g)
box("RoofMachineRoom",(12.1,50.6,-2.3),(6.2,2.45,5.3),"RoofBlue",g)
box("MachineRoomCap",(12.1,51.91,-2.3),(6.42,.23,5.5),"RoofCap",g)
for f in range(5):
    floor=.8+f*2.49
    box(f"ShopSpandrel{f}",(13,floor,4.13),(15.85,.21,.68),"SandCap",g)
    for j,x in enumerate((6.65,9.18,11.76,14.22,16.81,19.38)):
        y=floor+1.37
        box(f"ShopOpening{f}_{j}",(x,y,4.11),(1.62,1.78,.29),"PodiumShadow",g)
        box(f"ShopGlass{f}_{j}",(x,y+.03,4.255),(1.34,1.44,.064),("ResidentialGlaze","BlueWindow","Curtain")[(f+j)%3],g)
        if f != 0:
            box(f"ShopFrame{f}_{j}",(x,y,4.288),(.085,1.43,.09),"SandCap",g)
for j,x in enumerate((5.52,7.87,10.51,13,15.48,18.02,20.45)):
    box(f"PodiumBrickPier{j}",(x,7.1,4.21),(.29,12.82,.64),"PodiumPier",g)

for f in range(11):
    y=21.88+2.45*f
    box(f"CondominiumFloorReturn{f}",(13,y-.76,4.11),(15.82,.13,.46),"UpperSlab",g)
    for j,x in enumerate((6.7,9.18,11.77,14.23,16.84,19.39)):
        box(f"ApartmentFrame{f}_{j}",(x,y,4.11),(1.53,1.74,.22),"SillShade",g)
        box(f"ApartmentGlass{f}_{j}",(x,y+.04,4.222),(1.31,1.51,.065),("ResidentialGlaze","BlueWindow","UnlitGlaze","Curtain")[(j+f*3)%4],g)
        box(f"ApartmentMullion{f}_{j}",(x+.16,y,4.254),(.07,1.53,.09),"UpperSlab",g)
        if j in (0,2,3,5):
            box(f"BalconyFloor{f}_{j}",(x,y-.70,4.29),(1.84,.15,.9),"UpperSlab",g)
            box(f"BalconyGuard{f}_{j}",(x,y-.46,4.68),(1.74,.36,.13),"MintPier",g)
    for side,x,s in (("West",5.15,-1),("East",20.85,1)):
        for k,z in enumerate((-5.37,-2.85,1.14)):
            box(f"{side}Frame{f}_{k}",(x+s*.045,y,z),(.19,1.65,1.31),"SillShade",g)
            box(f"{side}Pane{f}_{k}",(x+s*.139,y+.03,z),(.067,1.38,1.1),("ResidentialGlaze","BlueWindow","UnlitGlaze")[(k+f)%3],g)
        box(f"{side}Sill{f}",(x+s*.17,y-.73,-2.1),(.38,.16,10.85),"UpperSlab",g)
for side,x,s in (("West",5.15,-1),("East",20.85,1)):
    box(f"{side}LiftTowerReturn",(x+s*.10,35.0,2.77),(.34,27.95,1.52),"MintPier",g)
    for f in range(4):
        for j,z in enumerate((-5.4,-2.78,1.22)):
            floor=2.1+f*2.65
            box(f"{side}StoreFrame{f}_{j}",(x+s*.06,floor,z),(.2,1.52,1.48),"PodiumShadow",g)
            box(f"{side}StorePane{f}_{j}",(x+s*.16,floor,z),(.075,1.29,1.25),"ResidentialGlaze",g)

# The wooded river cut is layered behind inhabited terraces, rather than
# painting skyline/trees behind the game camera or scaling distant cubes.
primitive("SlopeProfile","PrismMesh", "left_to_right = 0.37\nsize = Vector3(1, 1, 1)")
primitive("CanopyCrown","SphereMesh","radius = 0.5\nheight = 1.0\nradial_segments = 9\nrings = 4")
group("JialingHillside")
p="JialingHillside"
slopes = [
    ("HighBehindWest",(-67,25,-78),(90,69,27),"DistantHill",0),
    ("HighBehindLookout",(-12,24,-74),(109,66,30),"DistantHill",0),
    ("EastHaze", (63,16,-73),(100,51,30),"DistantHill",0),
    ("WestWoodRise",(-56,19,-55),(70,57,24),"MiddleHill",0),
    ("BehindApartments",(-11,17,-52),(72,55,21),"MiddleHill",0),
    ("EastWoodRise",(52,20,-53),(87,56,26),"MiddleHill",0),
    ("WestGardenRise",(-47,9,-28),(51,27,15),"NearHill",0),
    ("PlantedServiceSlope",(27,8,-22),(30,20,11),"NearCut",0),
    ("EastGardenRise",(53,9,-36),(54,31,17),"NearHill",0),
]
for name,pos,size,mat,rot in slopes:
    other(name,p,pos,"SlopeProfile",mat,size,(0,rot,0) if rot else None)
crowns=[
    (-71,16,-36,8),(-67,19,-36,6),(-62,16,-32,7),(-57,21,-33,7),
    (-52,24,-38,6),(-47,19,-31,7),(-42,22,-34,6),(-37,19,-30,7),
    (-32,23,-31,8),(-27,25,-34,6),(-21,28,-42,7),(-16,30,-41,6),
    (-12,27,-37,7),(-6,28,-40,9),(1,27,-43,8),(7,23,-37,7),
    (13,26,-44,7),(20,24,-40,7),(25,25,-43,8),(30,28,-43,7),
    (36,25,-37,7),(43,29,-43,8),(51,25,-37,7),(58,28,-45,8),
    (64,24,-38,7),(70,23,-33,9),(77,25,-41,8),
    (-54,11,-19,7),(-48,9,-16,6),(-43,12,-19,7),(-30,10,-18,7),
    (-18,9,-14,6),(-11,10,-15,8),(-6,9,-15,6),(1,10,-16,7),
    (11,8,-13,6),(24,10,-13,7),(28,11,-16,7),(32,9,-14,6),
    (40,9,-19,6),(49,12,-21,7),(56,10,-20,7),(63,11,-23,6),
]
for i,(x,y,z,span) in enumerate(crowns):
    other(f"CanopyShadow{i}",p,(x,y-1,z),"CanopyCrown","EvergreenShadow",(span,span*.75,span*.82))
    other(f"CanopyScallop{i}",p,(x-.24*span,y+.16*span,z+.21*span),"CanopyCrown",("EvergreenMid","CanopyLight","EvergreenMid")[i%3],(span*.72,span*.58,span*.6))

# Purpose-placed residential blocks. Each has a floor rhythm, a simple roof
# silhouette and embedded glazing. Foundations meet separate uphill benches.
blocks=[
    ("RidgeWestResidences", -65,19,-43, 16.7,7.0,7,5,"FarPale",0),
    ("RidgeGardenWalkups", -43,20,-45, 18.2,6.5,6,5,"FarBrick",1),
    ("WestStreetCourt", -35,2,-18, 14.8,8.2,7,4,"FarPale",2),
    ("YellowServiceHouses",-18,8,-25,10.6,6.4,6,4,"FarBrick",1),
    ("WestTallerApartment",-27,12,-31,11.2,7.6,10,4,"FarBlue",2),
    ("BehindLizibaWest", -6,12,-35,12.6,7.4,8,4,"FarPale",1),
    ("BehindLizibaEast", 28,12,-29,14.0,8.4,8,4,"FarPale",0),
    ("EastTenement", 41,6,-21,13.6,7.2,8,4,"FarBlue",2),
    ("EastReturnCourt", 55,3,-24,16.3,8.6,6,5,"FarBrick",0),
    ("EastHighBench", 61,18,-46,13.2,7.4,10,4,"FarPale",1),
    ("FarEastTerrace", 79,15,-44,13.2,6.8,8,4,"FarBlue",0),
]
for b,x,y,z,w,d,n,bays,mat,flip in blocks:
    group(b,(x,y,z))
    box("GroundedStoneBase",(0,-1.5,0),(w+1.1,3.2,d+1.1),"TerraceBase",b)
    ht=n*2.45
    box("BuildingMasonry",(0,ht/2,0),(w,ht,d),mat,b)
    box("SlabAndParapet",(0,ht+.13,0),(w+.38,.43,d+.4),"FarRoof",b)
    box("MechanicalPenthouse",(-w*.24 if flip else w*.21,ht+.8,-d*.1),(w*.26,1.5,d*.46),mat,b)
    box("VerticalStairBay",((-w*.36 if flip else w*.34),ht*.5,d/2-.09),(1.05,ht,.61),"FarRoof",b)
    for f in range(n):
        base=f*2.45
        if f%2==0 or flip==2:
            box(f"SillCourse{f}",(0,base+.35,d/2+.035),(w+.11,.13,.23),"FarRoof",b)
        for j in range(bays):
            xx=(j-(bays-1)*.5)*((w-1.3)/bays)
            box(f"Recess{f}_{j}",(xx,base+1.36,d/2+.015),(1.21,1.25,.13),"FarWindow",b)
        if flip in (1,2):
            for side,s in (("West",-1),("East",1)):
                for j,zz in enumerate((-d*.22,d*.16)):
                    box(f"{side}Recess{f}_{j}",(s*w/2,base+1.36,zz),(.13,1.1,1.02),"FarWindow",b)
    for f in (1,3,5,7):
        if f>=n:continue
        for j,xx in enumerate((-w*.24,w*.14)):
            box(f"BalconyRail{f}_{j}",(xx,f*2.45+.65,d/2+.23),(1.55,.36,.52),mat,b)

# Batch only distant repetitive window insets per building and silhouette.
# The hero windows and near structural supports remain individually editable.
batched = defaultdict(list)
unique = []
far_parents = {config[0] for config in blocks}
for spec in parts:
    name,parent,pos,mesh,material,scale,rot = spec
    if parent in far_parents and "Recess" in name:
        batched[parent, mesh, material].append(pos)
    else:
        unique.append(spec)
parts = unique

out = ["[gd_scene format=3]\n\n",
       '[ext_resource type="Texture2D" path="res://assets/art/cinematics/chongqing/liziba_hillside_canopy.png" id="Canopy"]\n\n']
out.append("""[sub_resource type="Shader" id="LeafSurface"]
code = "shader_type spatial;
render_mode unshaded;
uniform sampler2D leaf : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 haze : source_color = vec4(0.53, 0.61, 0.56, 1.0);
uniform float haze_mix = 0.22;
varying vec3 world_point;
varying vec3 world_normal;
void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 uvw = world_point * 0.072;
	vec3 blend = pow(abs(normalize(world_normal)), vec3(4.0));
	blend /= max(dot(blend, vec3(1.0)), 0.001);
	vec3 sample_leaf = texture(leaf, uvw.zy).rgb * blend.x;
	sample_leaf += texture(leaf, uvw.xz).rgb * blend.y;
	sample_leaf += texture(leaf, uvw.xy).rgb * blend.z;
	ALBEDO = mix(sample_leaf, haze.rgb, haze_mix);
}
"

""")
forest_mixes = {"DistantHill":.57,"MiddleHill":.34,"NearHill":.20,"NearCut":.27,
                "EvergreenShadow":.09,"EvergreenMid":.17,"CanopyLight":.24}
for name,color in palette.items():
    if name in forest_mixes:
        out.append(f'[sub_resource type="ShaderMaterial" id="{name}"]\nshader = SubResource("LeafSurface")\nshader_parameter/leaf = ExtResource("Canopy")\nshader_parameter/haze = {rgba(color)}\nshader_parameter/haze_mix = {forest_mixes[name]}\n\n')
    else:
        out.append(f'[sub_resource type="StandardMaterial3D" id="{name}"]\nshading_mode = 0\nalbedo_color = {rgba(color)}\n\n')
for size,id in boxes.items():
    out.append(f'[sub_resource type="BoxMesh" id="{id}"]\nsize = {v(size)}\n\n')
for id,(kind,props) in meshes.items():
    out.append(f'[sub_resource type="{kind}" id="{id}"]\n{props}\n\n')
for i,((parent,mesh,material),positions) in enumerate(batched.items()):
    values=[]
    for x,y,z in positions:
        values.extend((1,0,0,x,0,1,0,y,0,0,1,z))
    data = ", ".join(f"{v:.4g}" for v in values)
    out.append(f'[sub_resource type="MultiMesh" id="DistantBatch{i}"]\ntransform_format = 1\nmesh = SubResource("{mesh}")\ninstance_count = {len(positions)}\nbuffer = PackedFloat32Array({data})\n\n')
out.extend(['[node name="LizibaHillsideArchitecture" type="Node3D"]\n\n', *node_text()])
for i,((parent,mesh,material),positions) in enumerate(batched.items()):
    out.append(f'[node name="WindowBandBatch{i}" type="MultiMeshInstance3D" parent="{parent}"]\ncast_shadow = 0\nmaterial_override = SubResource("{material}")\nmultimesh = SubResource("DistantBatch{i}")\n\n')
kit.write_text("".join(out).rstrip()+"\n")

# Preserve track, piers, cameras, railings and rolling stock verbatim.
remove = re.compile(r"^(SkyHaze|DistantJialingRidge|TerraceBlock|TerraceRoof|TerraceWindow|FloorLedge|LeftElevationBand|TowerPanel|TowerWindow|TowerMullion|WestWindows|StationWindow|PortalFaceMullion|YellowCornerPier|RoofBand|RoofLedge)")
items = re.split(r"(?=\[node name=)",src)
prefix=items.pop(0)
prefix=prefix.replace('[sub_resource type="StandardMaterial3D" id="Color_8491a0"]', f'''[ext_resource type="PackedScene" path="{ARCH}" id="Hillside"]
[ext_resource type="Environment" path="res://scenes/chapter_09_chongqing/parts/liziba_day_haze.tres" id="DayHaze"]

[sub_resource type="StandardMaterial3D" id="Color_8491a0"]''')
for id,h in {"Color_c6b495":"899e96","Color_c5ad89":"a9b8a9","Color_baaa91":"97634e","Color_c5b59a":"b28571",
             "Color_9f8d78":"9b9989","Color_736f69":"615d56","Color_b7a48a":"b4a18d",
             "Color_decbac":"d3c6a8","Color_949187":"989888"}.items():
    prefix=re.sub(r'(\[sub_resource type="StandardMaterial3D" id="'+re.escape(id)+r'"\]\nshading_mode = 0\nalbedo_color = )[^\n]+',lambda m:m[1]+rgba(h),prefix)
prefix=prefix.replace("size = Vector3(3, 16, 6.4)","size = Vector3(3, 12.7, 6.4)")
sky=f'''[node name="HillsideArchitecture" parent="{SET}" instance=ExtResource("Hillside")]

'''
keeping=[]
for part in items:
    name=re.match(r'\[node name="([^"]+)"',part)[1]
    if name=="SkyHazeLow":
        keeping.append(sky)
    if remove.match(name):
        continue
    if name=="Camera":
        part=part.replace("current = true","environment = ExtResource(\"DayHaze\")\ncurrent = true")
    if name=="UpperServiceBay":
        part=part.replace("Vector3(22.5, 9.2, 1.6)","Vector3(22.5, 7.55, 1.6)")
    keeping.append(part)
body="".join(keeping)
assert body.count('[node name="HillsideArchitecture"') == 1
# Keep no unused generated subresources in the authored scene. Recursion
# preserves the native sky material and texture dependencies.
sub_pattern=re.compile(r'(?=\[sub_resource type=)')
blocks = sub_pattern.split(prefix)
resources={}
for b in blocks[1:]:
    resources[re.match(r'\[sub_resource type="[^"]+" id="([^"]+)"',b)[1]]=b
used=set(re.findall(r'SubResource\("([^"]+)"\)',body))
scan=list(used)
while scan:
    for dep in re.findall(r'SubResource\("([^"]+)"\)',resources[scan.pop()]):
        if dep not in used:
            used.add(dep)
            scan.append(dep)
outside.write_text((blocks[0]+"".join(b for id,b in resources.items() if id in used)+body).rstrip()+"\n")
